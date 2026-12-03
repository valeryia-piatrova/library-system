require "rails_helper"

RSpec.describe "Borrowing under concurrent requests" do
  self.use_transactional_tests = false

  after { [ Borrowing, Book, Reader ].each(&:delete_all) }

  def reader(card_number)
    Reader.create!(card_number:, name: "Reader #{card_number}", email: "r#{card_number}@example.test")
  end

  def race(*blocks)
    gate = Queue.new
    threads = blocks.map do |block|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          gate.pop
          block.call
          nil
        rescue => error
          error
        end
      end
    end
    blocks.size.times { gate << :go }
    threads.map(&:value)
  end

  it "lends one copy to only one of two readers" do
    book = Book.create!(serial_number: 123_456, title: "Solaris", author: "Lem")
    ada, bea = reader(654_321), reader(654_322)

    errors = race(-> { Book.find(book.id).borrow!(ada) }, -> { Book.find(book.id).borrow!(bea) })

    expect(errors.compact.map(&:class)).to eq([ ActiveRecord::RecordNotSaved ])
    expect(book.borrowings.count).to eq(1)
  end

  it "keeps one reader under the limit when two loans start at once" do
    ada = reader(654_321)
    (Reader::BORROWING_LIMIT - 1).times { Book.create!(serial_number: 100_000 + it, title: "Held", author: "A").borrow!(ada) }
    first, second = Book.create!(serial_number: 200_000, title: "A", author: "A"), Book.create!(serial_number: 200_001, title: "B", author: "B")

    errors = race(-> { first.reload.borrow!(Reader.find(ada.id)) }, -> { second.reload.borrow!(Reader.find(ada.id)) })

    expect(errors.compact.map(&:code)).to eq([ "borrowing_limit_reached" ])
    expect(ada.borrowings.active.count).to eq(Reader::BORROWING_LIMIT)
  end
end
