class YoutubeChannelsController < AdminController
  before_action :set_project
  before_action :set_channel

  def show; end
  def edit; end

  def update
    if @channel.update(channel_params)
      redirect_to project_youtube_channel_path(@project), notice: "Canal de cortes atualizado."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_project = @project = Project.find(params[:project_id])

  def set_channel
    @channel = @project.youtube_channel || @project.build_youtube_channel
  end

  def channel_params
    permitted = params.expect(youtube_channel: [ :channel_id, :channel_name, :refresh_token, :access_token ])
    permitted.delete(:refresh_token) if permitted[:refresh_token].blank?
    permitted.delete(:access_token) if permitted[:access_token].blank?
    permitted
  end
end
