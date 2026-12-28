module Video
  # Corta o trecho com ffmpeg. Short sai 9:16 com recorte central; regular
  # conserva o quadro da origem (16:9 se horizontal). Áudio é o do original.
  class ClipBuilder
    SHORT_WIDTH = 1080
    SHORT_HEIGHT = 1920
    REGULAR_WIDTH = 1920
    REGULAR_HEIGHT = 1080

    class FfmpegMissing < StandardError; end

    def self.available? = ENV["VIDEO_FAKE"] != "true" && system("which ffmpeg > /dev/null 2>&1")

    def initialize(clip)
      @clip = clip
    end

    def spec
      {
        "format" => @clip.format,
        "start" => @clip.start_seconds.to_f,
        "end" => @clip.end_seconds.to_f,
        "duration" => @clip.duration_seconds.to_f,
        "width" => target_width,
        "height" => target_height,
        "crop" => @clip.short? ? "center" : "source",
        "audio" => "source"
      }
    end

    def render!(output_path)
      raise FfmpegMissing, "ffmpeg não está instalado" unless self.class.available?
      raise "arquivo de origem ausente" unless @clip.source_video.file_attached?

      Dir.mktmpdir do |dir|
        input = File.join(dir, "source.mp4")
        File.binwrite(input, @clip.source_video.asset.file.download)
        run_ffmpeg(input, output_path)
      end
      output_path
    end

    private

    def target_width
      return SHORT_WIDTH if @clip.short?

      source_width = @clip.source_video.width.to_i
      source_height = @clip.source_video.height.to_i
      source_width >= source_height && source_width.positive? ? REGULAR_WIDTH : (source_width.positive? ? source_width : REGULAR_WIDTH)
    end

    def target_height
      return SHORT_HEIGHT if @clip.short?

      source_width = @clip.source_video.width.to_i
      source_height = @clip.source_video.height.to_i
      source_width >= source_height && source_height.positive? ? REGULAR_HEIGHT : (source_height.positive? ? source_height : REGULAR_HEIGHT)
    end

    def run_ffmpeg(input, output_path)
      command = [
        "ffmpeg", "-y",
        "-ss", @clip.start_seconds.to_f.to_s,
        "-to", @clip.end_seconds.to_f.to_s,
        "-i", input,
        "-vf", video_filter,
        "-c:v", "libx264", "-preset", "medium",
        "-c:a", "aac", "-movflags", "+faststart",
        output_path
      ]
      success = system(*command, out: File::NULL, err: File::NULL)
      raise "ffmpeg falhou ao cortar o vídeo" unless success
    end

    def video_filter
      if @clip.short?
        "scale=#{SHORT_WIDTH}:#{SHORT_HEIGHT}:force_original_aspect_ratio=increase," \
          "crop=#{SHORT_WIDTH}:#{SHORT_HEIGHT},format=yuv420p"
      else
        "scale=#{target_width}:#{target_height}:force_original_aspect_ratio=decrease," \
          "pad=#{target_width}:#{target_height}:(ow-iw)/2:(oh-ih)/2,format=yuv420p"
      end
    end
  end
end
