class ClipPublishAttempt < ApplicationRecord
  belongs_to :clip

  scope :successful, -> { where(outcome: "success") }
end
