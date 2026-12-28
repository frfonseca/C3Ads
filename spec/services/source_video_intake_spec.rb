require "rails_helper"

RSpec.describe SourceVideos::Intake do
  let(:project) { create(:project) }
  let(:authorization) { create(:source_authorization, project:, channel_id: "UCautorizado") }
  let(:client) { Youtube::FakeSourceClient.new }

  before do
    Youtube::FakeSourceClient.catalog = {
      "abcdefghijk" => {
        "title" => "Vídeo autorizado",
        "channel_id" => authorization.channel_id,
        "channel_name" => authorization.channel_name,
        "duration_seconds" => 125,
        "width" => 640,
        "height" => 360,
        "canonical_url" => "https://www.youtube.com/watch?v=abcdefghijk"
      },
      "zzzzzzzzzzz" => {
        "title" => "Vídeo de outro canal",
        "channel_id" => "UCoutrocanal",
        "channel_name" => "Outro Canal",
        "duration_seconds" => 125,
        "width" => 640,
        "height" => 360,
        "canonical_url" => "https://www.youtube.com/watch?v=zzzzzzzzzzz"
      }
    }
  end

  after { Youtube::FakeSourceClient.catalog = {} }

  it "grava o pedido quando o canal tem autorização ativa" do
    video = described_class.new(project, source_client: client).call("https://www.youtube.com/watch?v=abcdefghijk")

    expect(video).to be_persisted
    expect(video.source_authorization).to eq(authorization)
    expect(video).to be_pending_download
  end

  it "recusa download de canal sem autorização ativa e não grava nada" do
    expect {
      described_class.new(project, source_client: client).call("https://www.youtube.com/watch?v=zzzzzzzzzzz")
    }.to raise_error(described_class::Refused, /autorização ativa/)

    expect(project.source_videos.count).to eq(0)
  end

  it "recusa quando a autorização foi revogada" do
    authorization.revoke!

    expect {
      described_class.new(project, source_client: client).call("abcdefghijk")
    }.to raise_error(described_class::Refused)

    expect(SourceVideo.count).to eq(0)
  end

  it "recusa URL do Vimeo" do
    expect {
      described_class.new(project, source_client: client).call("https://vimeo.com/123456")
    }.to raise_error(described_class::Refused, /Vimeo/)
  end
end
