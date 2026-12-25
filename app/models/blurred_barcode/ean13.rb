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
  # Returns the valid Barcodes with the least doubt, the best ones first.
  def most_likely(doubts, per_first_digit: 30)
    doubts = doubts.to_a
    10.times.flat_map { |first| most_likely_starting_with(first, doubts, per_first_digit) }.sort.map(&:last)
  end

  private
    # Goes digit by digit keeping, for each checksum so far, the best ways to get
    # there. The checksum of a valid Barcode ends at 0.
    def most_likely_starting_with(first, doubts, count)
      ways = { first => [ [ 0.0, first.to_s ] ] }
      doubts.each_with_index do |shapes, position|
        offset = SHAPES_BY_FIRST_DIGIT[first][position] == "G" ? 10 : 0
        weight = position.even? ? 3 : 1
        longer = Hash.new { |hash, checksum| hash[checksum] = [] }
        ways.each do |checksum, prefixes|
          10.times do |digit|
            prefixes.each do |doubt, prefix|
              longer[(checksum + weight * digit) % 10] << [ doubt + shapes[offset + digit], "#{prefix}#{digit}" ]
            end
          end
        end
        ways = longer.transform_values { |prefixes| prefixes.min(count) }
      end
      ways[0]
    end
end
