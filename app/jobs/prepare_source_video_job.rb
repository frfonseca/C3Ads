# Duração, quadro e transcrição com timestamps. Em seguida dispara a sugestão.
class PrepareSourceVideoJob < ApplicationJob
  queue_as :video

  def perform(source_video_id)
    video = SourceVideo.find(source_video_id)
    return if video.ready?
    return unless video.file_attached?

    unless video.source_authorization.active?
      fail_video!(video, "autorização inativa para este canal")
      return
    end

    video.start_preparation! if video.may_start_preparation?
    probe!(video)
    transcript = Transcription::Transcriber.build.transcribe(video)
    video.update!(transcript:)
    video.finish_preparation! if video.may_finish_preparation?
    SuggestClipsJob.perform_later(video.id)
  rescue StandardError => e
    Rails.logger.error("[PrepareSourceVideoJob] video=#{source_video_id} #{e.class}: #{e.message}")
    fail_video!(video, e.message) if video
    raise
  end

  private

  def probe!(video)
    return unless Video::ClipBuilder.available?

    Dir.mktmpdir do |dir|
      path = File.join(dir, "source.mp4")
      File.binwrite(path, video.asset.file.download)
      duration = probe_duration(path)
      width, height = probe_size(path)
      video.update!(
        duration_seconds: duration.positive? ? duration : video.duration_seconds,
        width: width || video.width,
        height: height || video.height
      )
    end
  end

  def probe_duration(path)
    output = IO.popen([ "ffprobe", "-v", "error", "-show_entries", "format=duration",
                        "-of", "csv=p=0", path ], &:read)
    output.to_f
  end

  def probe_size(path)
    output = IO.popen([ "ffprobe", "-v", "error", "-select_streams", "v:0",
                        "-show_entries", "stream=width,height", "-of", "csv=p=0", path ], &:read)
    width, height = output.to_s.strip.split(",").map(&:to_i)
    [ width, height ]
  end

  def fail_video!(video, message)
    video.update!(failure_reason: message)
    video.mark_failed! if video.may_mark_failed?
    SystemAlert.raise_alert(
      kind: "source_prepare_failed",
      severity: "warning",
      message: "Falha ao preparar o vídeo #{video.video_id}: #{message}",
      context: { source_video_id: video.id, project_id: video.project_id }
    )
  end
end
