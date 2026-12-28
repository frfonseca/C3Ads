require "rails_helper"

RSpec.describe DispatchScheduledClipsJob do
  let(:project) { create(:project) }

  it "enfileira publicação só de corte agendado, vencido e aprovado" do
    due = create(:clip, :scheduled, project:, scheduled_for: 1.minute.ago)
    create(:clip, :scheduled, project:, scheduled_for: 2.hours.from_now)
    unapproved = create(:clip, :scheduled, project:, scheduled_for: 1.minute.ago)
    unapproved.update_columns(approved_at: nil, approved_by: nil)

    expect { described_class.perform_now }
      .to have_enqueued_job(PublishClipJob).with(due.id)
    expect(enqueued_jobs.count { |job| job[:job] == PublishClipJob }).to eq(1)
  end
end
