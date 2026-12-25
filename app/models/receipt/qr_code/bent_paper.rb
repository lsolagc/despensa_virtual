# Flattens the picture of a QR code printed on curled or folded paper.
#
# Parts of every QR code are the same: the marks in its corners, the dotted
# lines between them and the blank paper around. So this lays a grid of squares
# over the picture and bends it, little by little, until those parts fall where
# they should and every square is all dark or all light. Then it draws the code
# again, flat. It is arithmetic on pixels, not AI. Whoever reads the drawing
# refuses a wrong one, thanks to the error correction of QR codes.
class Receipt::QrCode::BentPaper
  WIDEST = 2000 # px; larger pictures are shrunk
  SQUARE = 6    # px per square of the code in the picture that is compared
  MARGIN = 10   # squares around the code kept in that picture
  CODES = 3     # sets of corners tried
  BENDS = [ -0.05, -0.033, -0.017, 0, 0.017, 0.033, 0.05 ].freeze
  STARTS = 6    # bends refined, of all the ones tried
  STEPS = [ 2.4, 1.2, 0.6, 0.3, 0.15, 0.3, 0.15 ].freeze # px
  ROUNDS = 4
  PATIENCE = 20 # seconds before giving up

  # image: a grey Vips::Image.
  def initialize(image)
    scale = WIDEST / [ image.width, image.height ].max.to_f
    @image = scale < 1 ? image.resize(scale) : image
  end

  # Drawings of the flat code, as Vips::Images: an Enumerator, because each one
  # takes time and is only needed when the ones before can't be read.
  def flat_codes
    Enumerator.new do |drawings|
      @give_up_at = now + PATIENCE
      Receipt::QrCode::Corners.new(@image).all.first(CODES).each { |corners| flatten(corners, drawings) }
    end
  end

  private
    def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)

    def flatten(corners, drawings)
      darkness, marks = close_up(corners)
      pattern, grids = likely_patterns(corners).map { |pattern|
        [ pattern, bent_grids(pattern, marks).max_by(STARTS) { |grid| pattern.score(darkness, grid) } ]
      }.max_by { |pattern, (best)| pattern.score(darkness, best) }

      grids&.each do |grid|
        STEPS.each do |step|
          return if now > @give_up_at
          grid = refine(darkness, pattern, grid, step)
          drawings << pattern.draw(darkness, grid)
        end
      end
    end

    # The code alone, SQUARE px per square, and where its corner marks are there.
    def close_up(corners)
      top_left, top_right, bottom_left = marks = [ corners.top_left, corners.top_right, corners.bottom_left ]
      margin = MARGIN * corners.square
      xs = marks.map(&:x) << top_right.x + bottom_left.x - top_left.x
      ys = marks.map(&:y) << top_right.y + bottom_left.y - top_left.y
      left, right = (xs.min - margin).floor.clamp(0..), (xs.max + margin).ceil.clamp(..@image.width)
      top, bottom = (ys.min - margin).floor.clamp(0..), (ys.max + margin).ceil.clamp(..@image.height)
      scale = SQUARE / corners.square
      picture = @image.crop(left, top, right - left, bottom - top).resize(scale)
      [ Receipt::QrCode::Darkness.new(picture), marks.map { |mark| [ (mark.x - left) * scale, (mark.y - top) * scale ] } ]
    end

    # QR codes have 21, 25, 29... squares a side. The corners tell more or less.
    def likely_patterns(corners)
      version = ((corners.side / corners.square + 7 - 17) / 4).round
      (version - 1..version + 1).select { |candidate| candidate.between?(2, 20) }
        .map { |candidate| Receipt::QrCode::Pattern.for(17 + 4 * candidate) }
    end

    # Grids as if the paper were bent this or that much, up and down or sideways.
    def bent_grids(pattern, marks)
      top_left, top_right, bottom_left = marks
      right, down = [ top_right, bottom_left ].map do |mark|
        mark.zip(top_left).map { |to, from| (to - from) * pattern.size / (pattern.size - 7) }
      end
      fourth = [ 0, 1 ].map { |axis| top_left[axis] + (right[axis] + down[axis]) * (pattern.size - 10) / pattern.size }

      BENDS.product(BENDS).flat_map do |bend|
        [ pattern.grid([ *marks, fourth ], down: down.map { |side| bend.map { |share| side * share } }),
          pattern.grid([ *marks, fourth ], right: right.map { |side| bend.map { |share| side * share } }) ]
      end
    end

    # Moves the grid one way at a time, while that makes it fit better.
    def refine(darkness, pattern, grid, step)
      best = pattern.score(darkness, grid)
      ROUNDS.times do
        before = best
        pattern.moves(step).each do |move|
          loop do
            moved = pattern.move(grid, *move)
            score = pattern.score(darkness, moved)
            break if score <= best + 1e-5
            grid, best = moved, score
          end
        end
        break if best - before < 1e-3
      end
      grid
    end
end
