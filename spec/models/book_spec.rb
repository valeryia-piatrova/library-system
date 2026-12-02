require "rails_helper"

RSpec.describe Book do
  let(:book) { Book.create!(serial_number: 123_456, title: "The Dispossessed", author: "Ursula K. Le Guin") }

  it "starts on the shelf" do
    expect(book).to be_available
  end
end
