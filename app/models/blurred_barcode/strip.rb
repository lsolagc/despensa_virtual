# One horizontal strip of the picture, as how dark each px is, and the ways an
# EAN-13 may lie across it.
class BlurredBarcode::Strip
  Ean13 = BlurredBarcode::Ean13

  # Where a Barcode may be: the px where its first bar starts and its last one
  # ends, the px its middle is shifted by (packs are curved) and which of the
  # BLURS explains it. The lower the cost, the more it looks like a Barcode.
  Fit = Data.define(:first, :last, :bend, :blur, :cost, :digit_costs) do
    def near?(other)
      (first - other.first).abs < 6 && (last - other.last).abs < 6
    end
  end

  WIDTHS = 100..420            # px between the first and the last bar
  QUIET = 6                    # px, and modules, that are light on each side
  SAMPLES = 2                  # per module
  NEARBY = 23 * SAMPLES        # samples that say what counts as light or dark
  BLURS = [ 0.5, 0.7, 0.9 ]    # in modules
  DRAWING_BLURS = [ 0.45, 0.6, 0.75, 0.9, 1.05 ]
  DRAWING_QUIET = 5            # modules drawn on each side of a whole Barcode
  LEFT_DIGITS = Array.new(6) { |i| 3 + 7 * i }
  RIGHT_DIGITS = Array.new(6) { |i| 50 + 7 * i }

  class << self
    # Whole Barcodes as each of these blurs shows them: [ barcode, blur, sample ].
    def draw(barcodes, blurs)
      quiet = "0" * DRAWING_QUIET
      modules = Numo::DFloat[*barcodes.map { |barcode| "#{quiet}#{Ean13.modules(barcode)}#{quiet}".chars.map(&:to_f) }]
      drawings = Numo::DFloat.zeros(barcodes.size, blurs.size, modules.shape[1] * SAMPLES)
      blurs.each_with_index do |blur, i|
        drawings[true, i, true] = levels(modules.dot(blurring(modules.shape[1], blur).transpose), least_contrast: 0.03)
      end
      drawings
    end

    # How dark each sample of these modules looks blurred. before and after: the
    # modules around them.
    def blurred(modules, blur, before: "0", after: "0")
      all = Numo::DFloat[*(before + modules + after).chars.map(&:to_f)]
      samples = (before.size * SAMPLES)...((before.size + modules.size) * SAMPLES)
      (blurring(all.size, blur) * all).sum(axis: 1)[samples]
    end

    # How much of each module every sample shows: [ sample, module ]. What is
    # beyond the first and the last module looks like them.
    def blurring(modules, blur)
      @blurring ||= {}
      @blurring[[ modules, blur ]] ||= Numo::DFloat[*Array.new(modules * SAMPLES) { |i|
        x = (i + 0.5) / SAMPLES
        upto = Array.new(modules + 1) { |edge| Math.erf((edge - x) / (blur * Math.sqrt(2))) / 2 }
        upto[0], upto[-1] = -0.5, 0.5
        upto.each_cons(2).map { |from, to| to - from }
      }]
    end

    # Between every row of one and every row of the other: [ row, other row ].
    def squared_distances(rows, others)
      (rows**2).sum(axis: 1).expand_dims(1) + (others**2).sum(axis: 1).expand_dims(0) -
        rows.expand_dims(1).mulsum(others.expand_dims(0), axis: 2) * 2
    end

    # Darkness compared with its surroundings, so that uneven light cancels out.
    # darkness: [ any, sample ].
    def levels(darkness, least_contrast:)
      count, size = darkness.shape
      from = Numo::Int32.new(size).seq(-NEARBY / 2).clip(0, size)
      to = Numo::Int32.new(size).seq(NEARBY / 2 + 1).clip(0, size)
      total = ->(values) do
        sums = Numo::DFloat.zeros(count, size + 1)
        sums[true, 1..] = values.cumsum(axis: 1)
        (sums[true, to] - sums[true, from]) / (to - from)
      end
      mean = total.(darkness)
      variance = total.(darkness**2) - mean**2
      (darkness - mean) / Numo::NMath.sqrt(variance.clip(least_contrast**2, nil))
    end
  end

  # A digit always has the same neighbours: a dark module before and a light one
  # after in the left half, the other way round in the right half.
  Shapes = Data.define(:left, :right, :guards)
  SHAPES = BLURS.map do |blur|
    draw = ->(modules, **around) { (blurred(modules, blur, **around) - 0.47) / 0.33 }
    Shapes.new(
      left: Numo::DFloat[*(Ean13::L + Ean13::G).map { |digit| draw.(digit, before: "01", after: "0") }],
      right: Numo::DFloat[*Ean13::R.map { |digit| draw.(digit, before: "10", after: "1") }],
      guards: { 0 => draw.("101"), 45 => draw.("01010", before: "1", after: "1"), 92 => draw.("101") }
    )
  end

  def self.grid(firsts, lasts, bends)
    Numo::DFloat[*firsts.product(lasts, bends)]
  end

  AROUND = grid([ -1.5, -1, -0.5, 0, 0.5, 1, 1.5 ], [ -1.5, -1, -0.5, 0, 0.5, 1, 1.5 ], [ -3, -2, -1, 0, 1, 2, 3 ])
  NEXT_TO = grid([ -1, -0.5, 0, 0.5, 1 ], [ -1, -0.5, 0, 0.5, 1 ], [ -1, 0, 1 ])
  AROUND_DRAWING = grid([ -1.2, -0.6, 0, 0.6, 1.2 ], [ -1.2, -0.6, 0, 0.6, 1.2 ], [ -3, -1.5, 0, 1.5, 3 ])

  def initialize(darkness)
    @darkness = darkness
  end

  # The two best guesses of where a Barcode is, if there may be one.
  def likely_fits
    ends = likely_ends
    return [] if ends.empty?

    places = Numo::DFloat[*ends.product([ -4, 0, 4 ]).map(&:flatten)]
    best_fits(places, BLURS.index(0.7), count: 2)
  end

  # The best Fit in this Strip close to another one of this Strip.
  def refine(fit)
    BLURS.each_index.flat_map { |blur| best_fits(place(fit) + AROUND, blur) }.min_by(&:cost)
  end

  # The best Fit in this Strip close to another one of the next Strip.
  def follow(fit)
    best_fits(place(fit) + NEXT_TO, fit.blur).first
  end

  # How different this Strip is from each drawing placed around fit: [ barcode, blur ].
  def misfits(drawings, fit)
    count, blurs, = drawings.shape
    levels = levels_across(place(fit) + AROUND_DRAWING)
    drawings = drawings.reshape(count * blurs, drawings.shape[2])
    nearest = self.class.squared_distances(drawings, levels).min_index(axis: 1) % levels.shape[0]
    ((drawings - levels[nearest, true])**2).clip(0, 3).mean(axis: 1).clip(0, 0.5).reshape(count, blurs)
  end

  # The same looking only where fit is, for many drawings.
  def quick_misfits(drawings, fit)
    ((drawings - levels_across(place(fit)).expand_dims(0))**2).clip(0, 3).mean(axis: 2)
  end

  private
    def place(fit)
      Numo::DFloat[[ fit.first, fit.last, fit.bend ]]
    end

    # Pairs of edges with a light margin outside them.
    def likely_ends
      strip = @darkness.to_a
      sorted = strip.sort
      light, dark = sorted[strip.size / 5], sorted[strip.size * 19 / 20]
      contrast = dark - light
      return [] if dark - sorted[strip.size / 20] < 20

      firsts, lasts = [], []
      (QUIET...(strip.size - QUIET - 3)).each do |x|
        before, step, after = strip[x] - strip[x - 1], strip[x + 1] - strip[x], strip[x + 2] - strip[x + 1]
        next if step.abs <= contrast * 0.12
        if step.positive? && step >= before && step >= after
          firsts << x + 0.5 if quiet?(strip[x - QUIET, QUIET], strip[x + 2], contrast)
        elsif step.negative? && step <= before && step <= after
          lasts << x + 0.5 if quiet?(strip[x + 2, QUIET], strip[x - 1], contrast)
        end
      end
      firsts.product(lasts).select { |first, last| WIDTHS.cover?(last - first) }
    end

    def quiet?(margin, bar, contrast)
      lightest, darkest = margin.minmax
      darkest - lightest < contrast * 0.35 && bar - margin.sum / margin.size > contrast * 0.18
    end

    # places: [ place, (first, last, bend) ].
    def best_fits(places, blur, count: 1)
      shapes = SHAPES[blur]
      darkness = darkness_across(places)
      levels = self.class.levels(darkness, least_contrast: 2)
      left = LEFT_DIGITS.map { |at| distances(levels, at, shapes.left) }
      right = RIGHT_DIGITS.map { |at| distances(levels, at, shapes.right) }
      costs = (left + right).sum { |digit| digit.min(axis: 1) } + quiet_costs(places, darkness) +
        shapes.guards.sum { |at, shape| distances(levels, at, shape.expand_dims(0))[true, 0] }

      costs.sort_index.to_a.first(count).map do |i|
        digit_costs = Numo::DFloat.new(12, 20).fill(1e6)
        left.each_with_index { |digit, position| digit_costs[position, true] = digit[i, true] }
        right.each_with_index { |digit, position| digit_costs[position + 6, 0...10] = digit[i, true] }
        Fit.new(*places[i, true].to_a, blur, costs[i], digit_costs)
      end
    end

    # How far each place is from each shape: [ place, shape ].
    def distances(levels, at, shapes)
      self.class.squared_distances(levels[true, (at * SAMPLES)...(at * SAMPLES + shapes.shape[1])], shapes) / SAMPLES
    end

    # The sides should be as light as the lightest bars' gaps.
    def quiet_costs(places, darkness)
      sorted = darkness.sort(axis: 1)
      light = sorted[true, sorted.shape[1] / 10].expand_dims(1)
      contrast = (sorted[true, sorted.shape[1] * 9 / 10].expand_dims(1) - light).clip(15, nil)
      first, last = places[true, 0].expand_dims(1), places[true, 1].expand_dims(1)
      out = (last - first) / Ean13::MODULES * ((Numo::DFloat.new(1, QUIET * SAMPLES).seq + 0.5) / SAMPLES + 1)
      [ first - out, last + out ].sum { |x| (((at(x) - light) / contrast).clip(0, 1.5)**2).sum(axis: 1) }
    end

    def levels_across(places)
      self.class.levels(darkness_across(places, quiet: DRAWING_QUIET), least_contrast: 0.03)
    end

    # How dark each sample of a Barcode in each place is: [ place, sample ].
    def darkness_across(places, quiet: 0)
      t = ((Numo::DFloat.new(1, (Ean13::MODULES + 2 * quiet) * SAMPLES).seq + 0.5) / SAMPLES - quiet) / Ean13::MODULES
      first, last, bend = 3.times.map { |i| places[true, i].expand_dims(1) }
      at(first + (last - first) * t + bend * (4 * t * (1 - t)).clip(0, nil))
    end

    # How dark the Strip is at these px, between two of them included.
    def at(px)
      px = px.clip(0, @darkness.size - 1.001)
      left = Numo::Int32.cast(px.floor)
      @darkness[left] + (@darkness[left + 1] - @darkness[left]) * (px - left)
    end
end
