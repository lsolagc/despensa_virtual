require "matrix"
require "numo/narray"
require "vips"

# What every QR code of one size has in common, and how well a grid of squares
# laid over a picture matches it.
#
# A grid says where in the picture each looked at point of the code is, as
# [ xs, ys ]. Both are sums of TERMS smooth surfaces, so it bends like paper.
class Receipt::QrCode::Pattern
  # Places looked at in each square, from its centre.
  SAMPLES = [ [ 0, 0 ], [ -0.3, -0.3 ], [ 0.3, -0.3 ], [ -0.3, 0.3 ], [ 0.3, 0.3 ] ].freeze
  TERMS = 10
  EVEN_SQUARES = 0.5 # weight of squares being all dark or all light
  EDGE = 2           # squares of blank paper around the code that count as part of it
  BLANK = 4          # squares of white around the drawing, that readers need
  DRAWN = 4          # px per square of the drawing

  def self.for(size)
    (@patterns ||= {})[size] ||= new(size)
  end

  attr_reader :size

  # size: squares a side.
  def initialize(size)
    @size = size
    @width = size + 2 * EDGE
    rows, columns = Numo::SFloat.new(@width, @width).seq.divmod(@width).map { |places| places.flatten - EDGE + 0.5 }
    @terms = terms(Numo::NArray.concatenate(SAMPLES.map { |right, _| columns + right }),
      Numo::NArray.concatenate(SAMPLES.map { |_, down| rows + down }))
    @fixed = fixed_squares
    @fixed_count = @fixed.abs.sum
  end

  # The grid that puts the three corner marks and the smaller fourth one at these
  # points of the picture. right, down: for x and y, how much it curves and
  # twists that way.
  def grid(marks, right: nil, down: nil)
    places = [ [ 3.5, 3.5 ], [ @size - 3.5, 3.5 ], [ 3.5, @size - 3.5 ], [ @size - 6.5, @size - 6.5 ] ]
    known = terms(*places.transpose.map { |numbers| Numo::SFloat.cast(numbers) }).to_a.transpose
    [ 0, 1 ].map do |axis|
      curves = [ 0, 0, 0, 0, 0, 0 ]
      curves[0], curves[5] = right[axis] if right
      curves[1], curves[4] = down[axis] if down
      left_over = known.zip(marks).map { |row, mark| mark[axis] - row.drop(4).zip(curves).sum { |term, curve| term * curve } }
      flat = Matrix[*known.map { |row| row.first(4) }].lup.solve(Vector[*left_over])
      (flat.to_a + curves).each_with_index.sum { |number, term| @terms[term, true] * number }
    end
  end

  # Every way of moving a grid by this many px: [ term, axis, change ].
  def moves(px)
    (0...TERMS).to_a.product([ 0, 1 ], [ px, -px ])
  end

  def move(grid, term, axis, change)
    grid.dup.tap { |moved| moved[axis] = grid[axis] + @terms[term, true] * change }
  end

  # 1 when the fixed parts are all in place, plus a share for even squares.
  def score(darkness, grid)
    squares = squares(darkness, grid)
    (squares * @fixed).sum / @fixed_count + EVEN_SQUARES * squares.abs.mean
  end

  def draw(darkness, grid)
    bytes = Numo::UInt8.cast(squares(darkness, grid) <= 0) * 255
    side = @size + 2 * BLANK
    Vips::Image.new_from_memory_copy(bytes.to_binary, @width, @width, 1, :uchar)
      .crop(EDGE, EDGE, @size, @size).embed(BLANK, BLANK, side, side, extend: :white).zoom(DRAWN, DRAWN)
  end

  private
    # How dark each square is.
    def squares(darkness, grid)
      darkness.at(*grid).reshape(SAMPLES.size, @width * @width).mean(axis: 0)
    end

    def terms(columns, rows)
      u, v = columns * 2 / @size - 1, rows * 2 / @size - 1
      Numo::NArray.vstack([ u.new_ones, u, v, u * v, u * u, v * v, u * u * v, u * v * v, v**3, u**3 ])
    end

    # 1 where every code is dark, -1 where it is light, 0 where it varies.
    def fixed_squares
      code = Numo::SFloat.zeros(@size, @size)
      [ [ 3, 3 ], [ 3, @size - 4 ], [ @size - 4, 3 ] ].each { |row, column| rings(code, row, column, 4, light: [ 2, 4 ]) }
      (8..@size - 9).each { |place| code[6, place] = code[place, 6] = place.even? ? 1 : -1 }
      rings(code, @size - 7, @size - 7, 2, light: [ 1 ])
      paper = Numo::SFloat.new(@width, @width).fill(-1)
      paper[EDGE...-EDGE, EDGE...-EDGE] = code
      paper.flatten
    end

    def rings(code, row, column, reach, light:)
      (-reach..reach).to_a.repeated_permutation(2) do |down, right|
        next unless (row + down).between?(0, @size - 1) && (column + right).between?(0, @size - 1)
        code[row + down, column + right] = light.include?([ down.abs, right.abs ].max) ? -1 : 1
      end
    end
end
