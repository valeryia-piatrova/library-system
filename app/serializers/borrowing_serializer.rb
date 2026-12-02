class BorrowingSerializer < Panko::Serializer
  attributes :id, :borrowed_at, :due_at, :returned_at, :overdue
  has_one :reader, serializer: ReaderSerializer

  def overdue
    object.overdue?
  end
end
