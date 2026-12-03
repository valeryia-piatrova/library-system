class Borrowing < ApplicationRecord
  has_paper_trail

  LOAN_PERIOD = 30.days

  belongs_to :book
  belongs_to :reader

  scope :active, -> { where(returned_at: nil) }
  scope :overdue, -> { active.where(due_at: ...Time.current) }

  validates :borrowed_at, :due_at, presence: true
  before_validation :set_due_at, on: :create

  def self.to_remind(today = Time.zone.today)
    due_in_0_days = active.where(due_at: today.all_day, due_today_reminder_sent: false)
    due_in_3_days = active.where(due_at: (today + 3.days).all_day, three_day_reminder_sent: false)
    due_in_0_days.or(due_in_3_days)
  end

  def overdue?
    returned_at.nil? && due_at.past?
  end

  private

  def set_due_at
    self.due_at ||= borrowed_at && borrowed_at + LOAN_PERIOD
  end
end
