class ReaderBorrowingSerializer < BorrowingSerializer
  has_one :book, serializer: BookReferenceSerializer
end
