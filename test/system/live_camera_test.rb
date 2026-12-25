require "application_system_test_case"

# Chrome's own fake camera, which films a moving test pattern in any size asked for.
class LiveCameraSystemTest < ApplicationSystemTestCase
  driven_by_chrome name: :cuprite_fake_camera,
    "use-fake-ui-for-media-stream" => nil, "use-fake-device-for-media-stream" => nil

  test "the camera opens in high resolution with a guide, and closes" do
    visit root_url
    assert_no_selector ".scanner-guide"

    click_on "Ler com a câmera"

    assert_text "Encaixe o código de barras na moldura."
    assert_selector ".scanner-guide"
    assert_equal [ 1920, 1080 ], evaluate_script("(video => [ video.videoWidth, video.videoHeight ])(document.querySelector('video'))")

    click_on "Fechar câmera"

    assert_no_selector ".scanner-guide"
    assert_no_text "Encaixe o código de barras na moldura."
    assert_button "Ler com a câmera"
  end
end

# The same fake camera filming one of the Barcode photos.
class LiveCameraReadingSystemTest < ApplicationSystemTestCase
  # Chrome tells the format by the extension, and one JPEG is a valid MJPEG video.
  FILM = Rails.root.join("tmp/barcode_film.mjpeg")

  driven_by_chrome name: :cuprite_filming_barcode,
    "use-fake-ui-for-media-stream" => nil, "use-fake-device-for-media-stream" => nil,
    "use-file-for-fake-video-capture" => FILM.to_s

  setup do
    FileUtils.mkdir_p FILM.dirname
    FileUtils.cp file_fixture("barcodes/ean13_3017620422003.jpg"), FILM
  end

  test "a Barcode in front of the camera is looked up without touching anything else" do
    Product.create!(name: "Nutella 400 g", barcode: "3017620422003")

    visit root_url
    click_on "Ler com a câmera"

    assert_selector "h1", text: "Dar entrada"
    assert_text "Nutella 400 g"
  end
end
