class Task < ApplicationRecord
  belongs_to :user

  enum :status, { pending: 0, in_progress: 1, completed: 2, cancelled: 3 }

  validates :title, presence: true
  validates :status, presence: true
  validates :due_date, presence: true
  validate :due_date_must_be_in_future, on: :create

  private

  def due_date_must_be_in_future
    return if due_date.blank?

    if due_date <= Time.current
      errors.add(:due_date, "must be in the future")
    end
  end
end
