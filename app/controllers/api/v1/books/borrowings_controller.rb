module Api
  module V1
    module Books
      class BorrowingsController < BaseController
        include BookScoped

        def create
          @book.borrow!(Reader.find_by!(card_number: params.expect(:reader_card_number)))
          render json: BookSerializer.new(context: { borrowings: true }).serialize_to_json(@book.reload), status: :created
        end
      end
    end
  end
end
