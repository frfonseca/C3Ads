class SourceVideosController < AdminController
  before_action :set_project
  before_action :set_source_video, only: :show

  def index
    @source_videos = @project.source_videos.order(created_at: :desc)
  end

  def show
    @clips = @source_video.clips.order(:id)
  end

  def create
    video = SourceVideos::Intake.new(@project).call(params[:url])
    redirect_to [ @project, video ], notice: "Baixando, transcrevendo e sugerindo cortes…"
  rescue SourceVideos::Intake::Refused => e
    redirect_to project_source_videos_path(@project), alert: e.message
  end

  private

  def set_project = @project = Project.find(params[:project_id])
  def set_source_video = @source_video = @project.source_videos.find(params[:id])
end
