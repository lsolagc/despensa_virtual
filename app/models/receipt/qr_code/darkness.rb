require "numo/narray"

# How dark each point of a picture is next to what is around it, from about -1
# (paper) to 1 (ink), so that shadows and faded ink don't matter.
class Receipt::QrCode::Darkness
  REACH = 12 # px that count as around

  def initialize(image)
    image = image.cast(:float).gaussblur(0.8)
    difference = image.gaussblur(REACH) - image
    contrast = (difference * difference).gaussblur(REACH)**0.5 + 0.001
    darkness = (difference / contrast).cast(:float)
    @width, @height = darkness.width, darkness.height
    @values = Numo::NMath.tanh(Numo::SFloat.from_binary(darkness.write_to_memory))
  end

  # xs, ys: arrays of positions in px. Interpolates between the four pixels around each.
  def at(xs, ys)
    xs, ys = xs.clip(0, @width - 1.01), ys.clip(0, @height - 1.01)
    left, top = Numo::Int32.cast(xs), Numo::Int32.cast(ys)
    right_share, bottom_share = xs - left, ys - top
    corner = top * @width + left
    upper = @values[corner] * (1 - right_share) + @values[corner + 1] * right_share
    lower = @values[corner + @width] * (1 - right_share) + @values[corner + @width + 1] * right_share
    upper * (1 - bottom_share) + lower * bottom_share
  end
end
