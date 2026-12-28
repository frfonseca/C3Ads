FactoryBot.define do
  factory :source_authorization do
    project
    platform { "youtube" }
    sequence(:channel_id) { |n| "UCchannel#{n}" }
    channel_url { "https://www.youtube.com/channel/#{channel_id}" }
    sequence(:channel_name) { |n| "Canal Autorizado #{n}" }
    authorized_by { "titular" }
    authorized_at { Time.current }
    scope { "cuts_and_publish" }
    evidence_note { "E-mail de autorização" }

    trait :revoked do
      revoked_at { Time.current }
    end

    trait :expired do
      expires_at { 1.day.ago }
    end
  end

  factory :source_video do
    project
    source_authorization { association :source_authorization, project: }
    platform { "youtube" }
    sequence(:video_id) { |n| format("vid%08d", n)[0, 11] }
    video_url { "https://www.youtube.com/watch?v=#{video_id}" }
    title { "Vídeo de origem" }
    channel_id { source_authorization.channel_id }
    channel_name { source_authorization.channel_name }
    duration_seconds { 125 }
    width { 640 }
    height { 360 }
    state { "ready" }

    trait :with_file do
      after(:create) do |video|
        asset = video.project.assets.create!(
          kind: "video",
          visibility: "private",
          title: video.title,
          file: {
            io: File.open(Rails.root.join("spec/fixtures/files/source.mp4")),
            filename: "source.mp4",
            content_type: "video/mp4"
          }
        )
        video.update!(asset:)
      end
    end
  end

  factory :clip do
    project
    source_video { association :source_video, :with_file, project: }
    source_authorization { source_video.source_authorization }
    format { "short" }
    start_seconds { 0 }
    end_seconds { 45 }
    duration_seconds { 45 }
    title { "Corte de teste" }
    description do
      Clips::Credit.block(
        channel_name: source_authorization.channel_name,
        video_url: source_video.original_url
      )
    end
    suggestion_reason { "abertura" }
    state { "generating" }

    trait :regular do
      format { "regular" }
      start_seconds { 0 }
      end_seconds { 90 }
      duration_seconds { 90 }
    end

    trait :pending_review do
      state { "pending_review" }
      after(:create) do |clip|
        next if clip.preview_asset&.file&.attached?

        asset = clip.project.assets.create!(
          kind: "video",
          visibility: "private",
          title: "Prévia #{clip.id}",
          file: {
            io: File.open(Rails.root.join("spec/fixtures/files/source.mp4")),
            filename: "preview.mp4",
            content_type: "video/mp4"
          }
        )
        clip.update!(preview_asset: asset)
      end
    end

    trait :approved do
      pending_review
      state { "approved" }
      approved_at { Time.current }
      approved_by { "frederico" }
    end

    trait :scheduled do
      approved
      state { "scheduled" }
      scheduled_for { 1.hour.ago }
    end
  end
end
