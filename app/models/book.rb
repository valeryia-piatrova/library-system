class Book < ApplicationRecord
  has_paper_trail

  enum :status, { available: "available", borrowed: "borrowed" }

  has_many :borrowings, -> { order(borrowed_at: :desc) }, dependent: :destroy
  has_one :active_borrowing, -> { where(returned_at: nil) }, class_name: "Borrowing"

  validates :serial_number, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 100_000, less_than_or_equal_to: 999_999 }, uniqueness: true
  validates :title, :author, presence: true

  def borrow!(reader, at: Time.current)
    with_lock do
      reader.lock!
      reader.ensure_can_borrow!
      raise ActiveRecord::RecordNotSaved, "Cannot borrow: book is #{status}" unless available?

      update!(status: :borrowed)
      borrowings.create!(reader:, borrowed_at: at)
    end
  end

  def return!(at: Time.current)
    with_lock do
      raise ActiveRecord::RecordNotSaved, "Cannot return: book is #{status}" unless borrowed?

      update!(status: :available)
      active_borrowing.update!(returned_at: at)
    end
  end
end
