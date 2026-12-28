require "rails_helper"

RSpec.describe "pipeline de cortes" do
  let(:project) { create(:project) }
  let!(:authorization) { create(:source_authorization, project:, channel_id: "UCautorizado") }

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
      }
    }
  end

  after { Youtube::FakeSourceClient.catalog = {} }

  it "baixa, transcreve, sugere e deixa os cortes em revisão, nunca publicados" do
    video = nil
    perform_enqueued_jobs { video = SourceVideos::Intake.new(project).call("abcdefghijk") }

    video.reload
    expect(video).to be_ready
    expect(video.asset).to be_present
    expect(video.asset.visibility).to eq("private")
    expect(video.transcript["segments"]).to be_present
    expect(video.clips).to be_present
    expect(video.clips.map(&:state).uniq).to eq([ "pending_review" ])
    expect(video.clips).to all(satisfy { |clip| clip.preview_ready? })
    expect(video.clips.map(&:description)).to all(include(authorization.channel_name))
    expect(video.clips.map(&:description)).to all(include(video.original_url))
    expect(video.clips.map(&:state)).not_to include("published")
  end

  it "não baixa de novo se o arquivo já estiver anexado" do
    video = create(:source_video, :with_file, project:, source_authorization: authorization,
                                             video_id: "abcdefghijk", state: "pending_download")
    fake = Youtube::FakeSourceClient.new
    allow(Youtube::SourceClient).to receive(:build).and_return(fake)

    DownloadSourceVideoJob.perform_now(video.id)

    expect(fake.calls.map { |c| c[:method] }).not_to include(:download)
    expect(video.reload.asset).to be_present
  end

  it "não sugere corte se a autorização foi revogada depois do download" do
    video = create(:source_video, :with_file, project:, source_authorization: authorization, state: "ready")
    authorization.revoke!

    SuggestClipsJob.perform_now(video.id)

    expect(video.clips.count).to eq(0)
  end
end
