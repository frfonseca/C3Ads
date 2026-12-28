# Publica um corte aprovado no canal de cortes.
# Idempotente: se youtube_video_id já existe, não envia de novo.
# Sem autorização ativa ou sem aprovação registrada, não publica.
class PublishClipJob < ApplicationJob
  queue_as :critical

  def perform(clip_id)
    clip = Clip.find(clip_id)

    return if clip.youtube_video_id.present?
    return unless clip.approval_recorded?
    return unless clip.authorization_active?
    return unless clip.credit_present?
    return unless clip.preview_ready?

    client = Youtube::Client.build(clip.youtube_channel || clip.project.youtube_channel)
    clip.start_publishing! if clip.may_start_publishing?

    Dir.mktmpdir do |dir|
      path = File.join(dir, "clip-#{clip.id}.mp4")
      File.binwrite(path, clip.preview_asset.file.download)

      response = client.upload(
        file_path: path,
        title: clip.title,
        description: clip.description,
        privacy_status: "public"
      )
      clip.update!(youtube_video_id: response["id"], youtube_upload_id: response["upload_id"],
                   published_at: Time.current)
      clip.mark_published! if clip.may_mark_published?
      record(clip, step: "upload", outcome: "success", upload_id: response["upload_id"],
             response_summary: response["id"])
    end
  rescue StandardError => e
    record(clip, step: "upload", outcome: "error", error_message: "#{e.class}: #{e.message}") if clip
    clip&.update(failure_reason: e.message)
    clip&.mark_failed! if clip&.may_mark_failed?
    raise
  end

  private

  def record(clip, **attrs)
    clip.clip_publish_attempts.create!(**attrs)
  rescue StandardError => e
    Rails.logger.warn("[PublishClipJob] falha ao registrar tentativa: #{e.message}")
  end
end
