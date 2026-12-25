require "open3"
require "vips"

# Reads the QR code in a picture of a Receipt, with ZXing's command line reader
# (Debian and Ubuntu package zxing-cpp-tools). ZXing expects flat paper, and
# receipts curl and fold, so when it fails BentPaper tries to flatten the code.
module Receipt::QrCode
  extend self

  COMMAND = %w[ ZXingReader -single -bytes -format QRCode ].freeze

  # picture: the path of an image file. Returns the QR code's text, or nil when
  # none can be read. Raises Vips::Error when the file is not a picture.
  def read(picture)
    image = Vips::Image.new_from_file(picture).autorot
    image = image.flatten if image.has_alpha?
    image = image.colourspace(:b_w).extract_band(0).cast(:uchar).copy_memory
    decode(image) || BentPaper.new(image).flat_codes.lazy.filter_map { |code| decode(code) }.first
  end

  private
    def decode(image)
      Tempfile.create([ "receipt", ".png" ]) do |file|
        image.pngsave(file.path, compression: 1)
        text, status = Open3.capture2(*COMMAND, file.path, err: File::NULL, binmode: true)
        text.force_encoding(Encoding::UTF_8).scrub.presence if status.success?
      end
    end
end
