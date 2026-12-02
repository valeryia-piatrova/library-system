require "rails_helper"

RSpec.describe Book do
  let(:book) { Book.create!(serial_number: 123_456, title: "The Dispossessed", author: "Ursula K. Le Guin") }
  let(:reader) { Reader.create!(card_number: 654_321, name: "Ada Reader", email: "Ada@Example.test") }

  it "starts on the shelf" do
    expect(book).to be_available
  end

  it "records a borrowing linked to its reader and a 30 day due date" do
    at = Time.zone.local(2026, 12, 1, 10)
    borrowing = book.borrow!(reader, at:)

    expect(book).to be_borrowed
    expect(borrowing.reader).to eq(reader)
    expect(borrowing).to have_attributes(due_at: at + 30.days)
  end

  it "refuses to lend a borrowed book twice" do
    book.borrow!(reader)

    expect { book.borrow!(reader) }.to raise_error(ActiveRecord::RecordNotSaved)
    expect(book.borrowings.count).to eq(1)
  end

  it "closes the active borrowing on return" do
    book.borrow!(reader)
    book.return!

    expect(book).to be_available
    expect(book.borrowings.sole.returned_at).to be_present
  end

  it "refuses to return a book that is on the shelf" do
    expect { book.return! }.to raise_error(ActiveRecord::RecordNotSaved)
  end

end
