class Reader < ApplicationRecord
  BORROWING_LIMIT = 5

  class BorrowingRefused < StandardError
    attr_reader :code

    def initialize(code, message)
      @code = code
      super(message)
    end
  end

  has_many :borrowings, dependent: :restrict_with_error

  normalizes :email, with: -> { it.strip.downcase }

  validates :card_number, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 100_000, less_than_or_equal_to: 999_999 }, uniqueness: true
  validates :name, presence: true
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }, uniqueness: { case_sensitive: false }

  def ensure_can_borrow!
    if borrowings.overdue.exists?
      raise BorrowingRefused.new("reader_has_overdue_borrowings", "Return overdue books before borrowing another one")
    elsif borrowings.active.count >= BORROWING_LIMIT
      raise BorrowingRefused.new("borrowing_limit_reached", "A reader can hold at most #{BORROWING_LIMIT} books at a time")
    end
  end
end
