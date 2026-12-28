require "rails_helper"

RSpec.describe PublishClipJob do
  let(:project) { create(:project) }

  it "não publica sem aprovação registrada" do
    clip = create(:clip, :scheduled, project:)
    clip.update_columns(approved_at: nil, approved_by: nil)
    fake = Youtube::FakeClient.new
    allow(Youtube::Client).to receive(:build).and_return(fake)

    described_class.perform_now(clip.id)

    expect(fake.calls).to be_empty
    expect(clip.reload).not_to be_published
  end

  it "não publica sem autorização ativa" do
    clip = create(:clip, :scheduled, project:)
    clip.source_authorization.revoke!
    fake = Youtube::FakeClient.new
    allow(Youtube::Client).to receive(:build).and_return(fake)

    described_class.perform_now(clip.id)

    expect(fake.calls).to be_empty
    expect(clip.reload).not_to be_published
  end

  it "publica com o fake, grava o id e não duplica no retry" do
    clip = create(:clip, :scheduled, project:)
    fake = Youtube::FakeClient.new
    allow(Youtube::Client).to receive(:build).and_return(fake)

    described_class.perform_now(clip.id)
    described_class.perform_now(clip.id)

    clip.reload
    expect(clip).to be_published
    expect(clip.youtube_video_id).to be_present
    expect(fake.calls.count { |c| c[:method] == :upload }).to eq(1)
    expect(fake.calls.first[:args][:description]).to include(clip.source_channel_name)
    expect(fake.calls.first[:args][:description]).to include(clip.original_video_url)
    expect(fake.calls.first[:args][:privacy_status]).to eq("public")
  end
end
