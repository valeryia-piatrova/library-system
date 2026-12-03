require "rails_helper"

RSpec.describe Reader do
  let(:reader) { Reader.create!(card_number: 654_321, name: "Ada Reader", email: "ada@example.test") }

  def lend(serial_number, at: Time.current)
    Book.create!(serial_number:, title: "Book #{serial_number}", author: "Author").borrow!(reader, at:)
  end

  it "stores and looks up emails in lowercase" do
    reader.update!(email: " Ada@Example.TEST ")

    expect(reader.email).to eq("ada@example.test")
    expect(Reader.find_by(email: "ADA@example.test")).to eq(reader)
    expect { Reader.create!(card_number: 654_322, name: "Twin", email: "ADA@EXAMPLE.TEST") }.to raise_error(ActiveRecord::RecordInvalid)
  end

  it "may hold up to the borrowing limit" do
    Reader::BORROWING_LIMIT.times { lend(100_000 + it) }

    expect { lend(200_000) }.to raise_error(Reader::BorrowingRefused) { expect(it.code).to eq("borrowing_limit_reached") }
    expect(Book.find_by(serial_number: 200_000)).to be_available
  end

  it "gets a slot back after returning a book" do
    Reader::BORROWING_LIMIT.times { lend(100_000 + it) }
    Book.find_by(serial_number: 100_000).return!

    expect { lend(200_000) }.not_to raise_error
  end

  it "cannot borrow while holding an overdue book" do
    lend(100_000, at: 31.days.ago)

    expect { lend(200_000) }.to raise_error(Reader::BorrowingRefused) { expect(it.code).to eq("reader_has_overdue_borrowings") }
  end

  it "can borrow again once the overdue book is back" do
    lend(100_000, at: 31.days.ago)
    Book.find_by(serial_number: 100_000).return!

    expect { lend(200_000) }.not_to raise_error
  end
end
