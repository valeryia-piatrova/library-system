module Api
  module V1
    module Readers
      class BorrowingsController < BaseController
        STATUSES = %w[active overdue].freeze

        def index
          reader = Reader.find_by!(card_number: params[:reader_card_number])
          borrowings = reader.borrowings.includes(:book, :reader).order(borrowed_at: :desc)
          borrowings = borrowings.public_send(params[:status]) if params[:status].in?(STATUSES)

          render json: Panko::ArraySerializer.new(borrowings, each_serializer: ReaderBorrowingSerializer).to_json
        end
      end
    end
  end
end
