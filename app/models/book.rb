class Book < ApplicationRecord
  enum :status, { available: "available", borrowed: "borrowed" }

  validates :serial_number, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 100_000, less_than_or_equal_to: 999_999 }, uniqueness: true
  validates :title, :author, presence: true

end
