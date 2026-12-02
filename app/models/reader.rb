class Reader < ApplicationRecord
  has_many :borrowings, dependent: :restrict_with_error

  normalizes :email, with: -> { it.strip.downcase }

  validates :card_number, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 100_000, less_than_or_equal_to: 999_999 }, uniqueness: true
  validates :name, presence: true
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }, uniqueness: { case_sensitive: false }
end
