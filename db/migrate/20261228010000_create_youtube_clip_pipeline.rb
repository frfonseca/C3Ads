class CreateYoutubeClipPipeline < ActiveRecord::Migration[8.1]
  def change
    create_table :source_authorizations do |t|
      t.references :project, null: false, foreign_key: true
      t.string :platform, null: false, default: "youtube"
      t.string :channel_id, null: false
      t.string :channel_url, null: false
      t.string :channel_name, null: false
      t.string :authorized_by, null: false
      t.datetime :authorized_at, null: false
      t.datetime :expires_at
      t.string :scope, null: false, default: "cuts_and_publish"
      t.text :evidence_note
      t.datetime :revoked_at
      t.timestamps
    end
    add_index :source_authorizations, [ :project_id, :platform, :channel_id ],
              name: "idx_source_auth_project_platform_channel"

    create_table :youtube_channels do |t|
      t.references :project, null: false, foreign_key: true, index: { unique: true }
      t.string :channel_id
      t.string :channel_name
      t.text :access_token
      t.text :refresh_token
      t.datetime :token_expires_at
      t.timestamps
    end

    create_table :source_videos do |t|
      t.references :project, null: false, foreign_key: true
      t.references :source_authorization, null: false, foreign_key: true
      t.references :asset, foreign_key: true
      t.string :platform, null: false, default: "youtube"
      t.string :video_id, null: false
      t.string :video_url, null: false
      t.string :title
      t.string :channel_id, null: false
      t.string :channel_name, null: false
      t.decimal :duration_seconds, precision: 10, scale: 3
      t.integer :width
      t.integer :height
      t.string :state, null: false, default: "pending_download"
      t.text :failure_reason
      t.jsonb :transcript
      t.datetime :downloaded_at
      t.timestamps
    end
    add_index :source_videos, [ :project_id, :video_id ]

    create_table :clips do |t|
      t.references :project, null: false, foreign_key: true
      t.references :source_video, null: false, foreign_key: true
      t.references :source_authorization, null: false, foreign_key: true
      t.references :youtube_channel, foreign_key: true
      t.references :preview_asset, foreign_key: { to_table: :assets }
      t.string :format, null: false
      t.decimal :start_seconds, precision: 10, scale: 3, null: false
      t.decimal :end_seconds, precision: 10, scale: 3, null: false
      t.decimal :duration_seconds, precision: 10, scale: 3, null: false
      t.string :title
      t.text :description
      t.text :suggestion_reason
      t.string :state, null: false, default: "draft"
      t.datetime :approved_at
      t.string :approved_by
      t.datetime :scheduled_for
      t.datetime :published_at
      t.string :youtube_video_id
      t.string :youtube_upload_id
      t.text :failure_reason
      t.jsonb :generation_meta
      t.timestamps
    end
    add_index :clips, [ :project_id, :state ]
    add_index :clips, :youtube_video_id, unique: true, where: "youtube_video_id IS NOT NULL"
    add_index :clips, :scheduled_for

    create_table :clip_publish_attempts do |t|
      t.references :clip, null: false, foreign_key: true
      t.string :step, null: false
      t.string :outcome, null: false
      t.string :upload_id
      t.text :request_summary
      t.text :response_summary
      t.text :error_message
      t.timestamps
    end
    add_index :clip_publish_attempts, [ :clip_id, :step ]

    add_reference :generation_costs, :source_video, foreign_key: true
    add_reference :generation_costs, :clip, foreign_key: true
  end
end
