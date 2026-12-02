class Borrowing < ApplicationRecord
  has_paper_trail

  LOAN_PERIOD = 30.days

  belongs_to :book
  belongs_to :reader

  scope :active, -> { where(returned_at: nil) }
  scope :overdue, -> { active.where(due_at: ...Time.current) }

  validates :borrowed_at, :due_at, presence: true
  before_validation :set_due_at, on: :create

  def overdue?
    returned_at.nil? && due_at.past?
  end

  private

  def set_due_at
    self.due_at ||= borrowed_at && borrowed_at + LOAN_PERIOD
  end
end
