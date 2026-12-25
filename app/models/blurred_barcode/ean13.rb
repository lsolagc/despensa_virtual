# The EAN-13 design: which bars draw each digit, and which digits make a valid
# Barcode.
module BlurredBarcode::Ean13
  extend self

  MODULES = 95 # the width of an EAN-13, counted in its thinnest bars

  # Each digit is 7 modules, dark (1) or light (0). The first six drawn digits
  # come in two shapes, L and G. The very first digit has no bars of its own: it
  # is told by which of those six are G.
  L = %w[ 0001101 0011001 0010011 0111101 0100011 0110001 0101111 0111011 0110111 0001011 ].freeze
  R = L.map { |digit| digit.tr("01", "10") }.freeze
  G = R.map(&:reverse).freeze
  SHAPES_BY_FIRST_DIGIT = %w[ LLLLLL LLGLGG LLGGLG LLGGGL LGLLGG LGGLLG LGGGLL LGLGLG LGLGGL LGGLGL ].freeze

  # The modules of a whole Barcode.
  def modules(barcode)
    first, *digits = barcode.chars.map(&:to_i)
    left = digits.first(6).zip(SHAPES_BY_FIRST_DIGIT[first].chars).map { |digit, shape| (shape == "G" ? G : L)[digit] }
    "101#{left.join}01010#{digits.last(6).map { |digit| R[digit] }.join}101"
  end

  # doubts[position, shape]: how badly each shape explains each of the 12 drawn
  # digits. Shapes 0-9 are L (R in the right half) and 10-19 are G.
  # Returns, for each first digit, the valid Barcodes with the least doubt.
  #
  # Goes digit by digit keeping, for each first digit and each checksum so far,
  # the best ways to get there. The checksum of a valid Barcode ends at 0.
  def most_likely(doubts, per_first_digit: 30)
    ways = Numo::DFloat.new(10, 10, 1).fill(IMPOSSIBLE)
    10.times { |first| ways[first, first, 0] = 0 }
    prefixes = Numo::Int64.new(10, 1, 1).seq + Numo::Int64.zeros(1, 10, 1)

    12.times do |position|
      # Every way with every digit after it: [ first digit, new checksum, digit, way ].
      longer = ways[true, CHECKSUM_BEFORE[position % 2], true].reshape(10, 10, 10, ways.shape[2]) +
        doubts[position, true][SHAPES[position]].reshape(10, 1, 10, 1)
      digits = prefixes[true, CHECKSUM_BEFORE[position % 2], true].reshape(*longer.shape) * 10 + DIGITS

      size = longer.shape[2] * longer.shape[3]
      best = longer.reshape(10, 10, size).sort_index(axis: 2)[true, true, 0...[ size, per_first_digit ].min]
      ways, prefixes = longer[best], digits[best]
    end

    ways[true, 0, true].flatten.to_a.zip(prefixes[true, 0, true].flatten.to_a)
      .filter_map { |doubt, barcode| barcode.to_s.rjust(13, "0") if doubt < IMPOSSIBLE }
  end

  IMPOSSIBLE = 1e6
  DIGITS = Numo::Int64.new(1, 1, 10, 1).seq

  # The shape each digit takes, by position and first digit: [ first digit, digit ].
  SHAPES = Array.new(12) do |position|
    Numo::Int32[*SHAPES_BY_FIRST_DIGIT.map { |shapes| Array.new(10) { |digit| shapes[position] == "G" ? digit + 10 : digit } }]
  end

  # The checksum before adding a digit, for each checksum after it. Digits count
  # 3 times in even positions and once in odd ones.
  CHECKSUM_BEFORE = [ 3, 1 ].map do |weight|
    Numo::Int32[*Array.new(10) { |after| Array.new(10) { |digit| (after - weight * digit) % 10 } }.flatten]
  end
end
