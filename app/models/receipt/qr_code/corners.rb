# Finds the three square marks in the corners of a QR code: whatever way they are
# crossed, dark and light alternate in widths 1, 1, 3, 1, 1.
class Receipt::QrCode::Corners
  Mark = Data.define(:x, :y, :size) do
    def near?(other) = (x - other.x).abs < size / 2 && (y - other.y).abs < size / 2
  end

  # The marks of one QR code. Each is 7 of its squares wide.
  Found = Data.define(:top_left, :top_right, :bottom_left) do
    def square = [ top_left, top_right, bottom_left ].sum(&:size) / 21.0
    def right = [ top_right.x - top_left.x, top_right.y - top_left.y ]
    def down = [ bottom_left.x - top_left.x, bottom_left.y - top_left.y ]
    # Between the centres of two marks.
    def side = (Math.hypot(*right) + Math.hypot(*down)) / 2
  end

  ROW_STEP = 2
  MOST_MARKS = 8

  # image: a grey Vips::Image.
  def initialize(image)
    dark = image.gaussblur(1) < image.gaussblur([ image.width, image.height ].min / 50.0) - 6
    @rows = lines(dark)
    @columns = lines(dark.rot90.fliphor)
  end

  # The likeliest QR code first.
  def all
    marks.permutation(3).filter_map do |top_left, top_right, bottom_left|
      found = Found.new(top_left:, top_right:, bottom_left:)
      doubt = doubt_about(found)
      [ doubt, found ] if doubt
    end.sort_by(&:first).map(&:last)
  end

  private
    # One string per line of pixels, "1" where it is dark.
    def lines(dark)
      dark.linear(1 / 255.0, 48).cast(:uchar).write_to_memory.scan(/.{#{dark.width}}/mn)
    end

    def marks
      votes = Hash.new(0)
      0.step(@rows.size - 1, ROW_STEP) do |y|
        crossings(@rows[y]).each do |x, _|
          mark = mark_at(x, y) or next
          votes[votes.each_key.find { |other| other.near?(mark) } || mark] += 1
        end
      end
      votes.sort_by { |mark, count| -count / mark.size }.first(MOST_MARKS).map(&:first)
    end

    # Checks the other direction, and then this one again through the centre.
    def mark_at(x, y)
      center_y, height = crossing_at(@columns[x.round], y)
      center_x, width = crossing_at(@rows[center_y.round], x) if center_y
      Mark.new(x: center_x, y: center_y, size: (width + height) / 2) if center_x && width.between?(height / 2, height * 2)
    end

    def crossing_at(line, position)
      crossings(line).find { |center, size| (center - position).abs < size / 7 }
    end

    # [ center, size ] of each place where a line seems to cross a mark.
    def crossings(line)
      @crossings ||= {}.compare_by_identity
      @crossings[line] ||= begin
        ends = [ 0 ]
        line.scan(/1+|0+/) { ends << $~.end(0) }
        first = line.start_with?("1") ? 0 : 1
        first.step(ends.size - 6, 2).filter_map do |i|
          size = (ends[i + 5] - ends[i]).to_f
          [ (ends[i + 2] + ends[i + 3]) / 2.0, size ] if mark?(ends[i, 6].each_cons(2).map { |from, to| (to - from) * 7 / size })
        end
      end
    end

    def mark?(widths)
      widths[2].between?(2, 4) && widths.values_at(0, 1, 3, 4).all? { |width| width.between?(0.35, 2) }
    end

    # How far three marks are from the corners of a square, or nil when they
    # can't be: it takes similar sizes, a right angle and two equal sides.
    def doubt_about(found)
      right, down = found.right, found.down
      width, height = Math.hypot(*right), Math.hypot(*down)
      return if width.zero? || height.zero? || right[0] * down[1] < right[1] * down[0]

      sizes = [ found.top_left, found.top_right, found.bottom_left ].map(&:size)
      doubts = [
        (right[0] * down[0] + right[1] * down[1]).abs / (width * height),
        Math.log(width / height).abs,
        Math.log(sizes.max / sizes.min)
      ]
      doubts.sum if doubts.all? { |doubt| doubt < 0.6 } && width > found.square * 12
    end
end
