module Api
  module V1
    module Books
      class ReturnsController < BaseController
        include BookScoped

        def create
          @book.return!
          render json: BookSerializer.new(context: { borrowings: true }).serialize_to_json(@book.reload)
        end
      end
    end
  end
end
