class BookSerializer < Panko::Serializer
  attributes :id, :serial_number, :title, :author, :available
  has_many :borrowings, serializer: BorrowingSerializer

  def self.filters_for(context, _scope)
    context&.dig(:borrowings) ? {} : { except: [ :borrowings ] }
  end

  def available
    object.available?
  end
end
