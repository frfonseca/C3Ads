require "rails_helper"

RSpec.describe "Fila de cortes", type: :request do
  let(:project) { create(:project) }

  before do
    host! "app.lvh.me"
    post session_path, params: { password: ENV.fetch("ADMIN_PASSWORD", "troque-me") }
  end

  it "registra quem aprovou o corte" do
    clip = create(:clip, :pending_review, project:)

    post approve_project_clip_path(project, clip)

    clip.reload
    expect(clip.approved_by).to be_present
    expect(clip.approved_at).to be_present
    expect(clip).to be_approved
  end

  it "não aprova corte sem prévia" do
    clip = create(:clip, project:, state: "pending_review")

    post approve_project_clip_path(project, clip)

    expect(clip.reload).to be_pending_review
  end

  it "recusa salvar descrição sem crédito" do
    clip = create(:clip, :pending_review, project:)

    patch project_clip_path(project, clip), params: { clip: { description: "sem crédito" } }

    expect(response).to have_http_status(:unprocessable_entity)
    expect(clip.reload.description).to include(clip.source_channel_name)
  end

  it "não aceita a pessoa escolher o corte" do
    clip = create(:clip, :pending_review, project:)

    patch project_clip_path(project, clip), params: { clip: { start_seconds: 10, end_seconds: 20, format: "regular" } }

    clip.reload
    expect(clip.start_seconds).to eq(0)
    expect(clip.end_seconds).to eq(45)
    expect(clip.format).to eq("short")
  end

  it "recusa pedido de vídeo de canal não autorizado" do
    create(:source_authorization, project:, channel_id: "UCautorizado")
    Youtube::FakeSourceClient.catalog = {
      "zzzzzzzzzzz" => {
        "title" => "Outro",
        "channel_id" => "UCoutro",
        "channel_name" => "Outro",
        "duration_seconds" => 125,
        "canonical_url" => "https://www.youtube.com/watch?v=zzzzzzzzzzz"
      }
    }

    expect {
      post project_source_videos_path(project), params: { url: "https://www.youtube.com/watch?v=zzzzzzzzzzz" }
    }.not_to change(SourceVideo, :count)

    expect(response).to redirect_to(project_source_videos_path(project))
  ensure
    Youtube::FakeSourceClient.catalog = {}
  end
end
