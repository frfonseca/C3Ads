require "rails_helper"
require "zip"

RSpec.describe Clips::Exporter do
  it "entrega o arquivo cortado, o título e a descrição com crédito" do
    clip = create(:clip, :approved)
    zip = described_class.new(clip).call
    entries = []
    texto = nil
    Zip::File.open_buffer(zip.string) do |z|
      entries = z.map(&:name)
      texto = z.get_entry("publicacao.txt").get_input_stream.read
    end

    expect(entries).to include("publicacao.txt", "corte.mp4")
    expect(texto).to include(clip.title)
    expect(texto).to include(clip.source_channel_name)
    expect(texto).to include(clip.original_video_url)
  end
end
