require "vips"

# Reads an EAN-13 Barcode the browser could not: small, blurred, curved or
# partly covered by glare, as a shiny pack looks to a webcam (ADR 0005).
#
# A usual reader measures the width of each bar, so it has to tell every bar
# apart. This one works the other way round: it knows how each digit looks once
# blurred, picks the Barcodes that could explain the picture, draws each of them
# whole and keeps the one that looks most like it. It is arithmetic on pixels,
# not AI.
class BlurredBarcode
  STRIP_HEIGHT = 6     # px averaged into one Strip, to cancel noise
  PLACES = 3           # places in the picture tried as the Barcode
  WORST_FIT = 34       # a Strip that fits worse than this is glare or background
  MOST_DOUBT = 4.0     # how much one Strip may say against a digit
  CANDIDATES = 20      # Barcodes compared carefully with the picture
  MOST_MISFIT = 0.28   # how different from its drawing a Barcode may look
  LEAST_MARGIN = 0.1   # how much worse than it the second best has to look

  # picture: the bytes of an image file. Returns the Barcode, or nil when none
  # stands out. A wrong one is rare but possible: ask for two pictures to agree.
  def self.read(picture)
    new(picture).read
  end

  def initialize(picture)
    image = Vips::Image.new_from_buffer(picture, "").colourspace(:b_w).extract_band(0).cast(:double)
    image = image.crop(0, 0, image.width, image.height / STRIP_HEIGHT * STRIP_HEIGHT)
    darkness = image.shrinkv(STRIP_HEIGHT).linear(-1, 255)
    pixels = Numo::DFloat.from_binary(darkness.write_to_memory, [ darkness.height, darkness.width ])
    @strips = Array.new(darkness.height) { |row| Strip.new(pixels[row, true]) }
  end

  def read
    readings = likely_places.lazy.map { |row, fit| reading(follow(row, fit)) }
    readings.find { |reading| reading[:misfit] <= MOST_MISFIT && reading[:margin] >= LEAST_MARGIN }&.fetch(:barcode)
  end

  private
    # The clearest Strip of each place that looks like a Barcode: [ row, Fit ].
    def likely_places
      fits = @strips.each_with_index.flat_map { |strip, row| strip.likely_fits.map { |fit| [ row, fit ] } }
      fits.sort_by { |_, fit| fit.cost }.each_with_object([]) do |(row, fit), places|
        places << [ row, fit ] if places.size < PLACES && places.none? { |_, other| other.near?(fit) }
      end
    end

    # Follows the Barcode up and down from there, as it leans and curves.
    # Returns [ Strip, Fit ] pairs.
    def follow(row, fit)
      fit = @strips[row].refine(fit)
      found = [ [ @strips[row], fit ] ]
      [ @strips.drop(row + 1), @strips.take(row).reverse ].each do |strips|
        last, misses = fit, 0
        strips.each do |strip|
          nearest = strip.follow(last)
          if nearest.cost < WORST_FIT
            last, misses = nearest, 0
            found << [ strip, nearest ]
          else
            misses += 1
          end
          break if misses == 2
        end
      end
      found
    end

    def reading(found)
      doubts = found.sum { |_, fit| (fit.digit_costs - fit.digit_costs.min(axis: 1).expand_dims(1)).clip(0, MOST_DOUBT) }
      barcodes = Ean13.most_likely(doubts)
      drawings = Strip.draw(barcodes)

      # A quick look at them all, then a careful one at the most similar.
      similar = misfits(found) { |strip, fit| strip.quick_misfits(drawings, fit) }.sort_index[0...CANDIDATES]
      misfits = misfits(found) { |strip, fit| strip.misfits(drawings[similar, true, true], fit) }
      best, second = misfits.sort_index[0..1].to_a
      { barcode: barcodes[similar[best]], misfit: misfits[best], margin: (misfits[second] - misfits[best]) * found.size }
    end

    # By Barcode. The blur is the same in the whole picture, so the one that
    # explains it best is chosen after adding up what every Strip says.
    def misfits(found, &)
      (found.sum(&) / found.size).min(axis: 1)
    end
end
