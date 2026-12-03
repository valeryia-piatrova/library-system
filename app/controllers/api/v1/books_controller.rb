module Api
  module V1
    class BooksController < BaseController
      PAGE_SIZE = 100

      def index
        books = Book.order(:serial_number).limit(PAGE_SIZE)
        books = books.where("serial_number > ?", params[:after].to_i) if params[:after]
        render json: Panko::ArraySerializer.new(books, each_serializer: BookSerializer).to_json
      end

      def show
        books = Book.all
        include_borrowings = ActiveModel::Type::Boolean.new.cast(params[:borrowings])
        books = books.includes(borrowings: :reader) if include_borrowings
        book = books.find_by!(serial_number: params[:serial_number])
        render json: BookSerializer.new(context: { borrowings: include_borrowings }).serialize_to_json(book)
      end

      def create
        book = Book.create!(book_params)
        render json: BookSerializer.new.serialize_to_json(book), status: :created
      end

      def destroy
        find_book.destroy!
        head :no_content
      end

      private

      def book_params
        params.permit(:serial_number, :title, :author)
      end

      def find_book
        Book.find_by!(serial_number: params[:serial_number])
      end
    end
  end
end
