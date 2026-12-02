module Api
  module V1
    class ReadersController < BaseController
      def create
        reader = Reader.create!(reader_params)
        render json: ReaderSerializer.new.serialize_to_json(reader), status: :created
      end

      def show
        render json: ReaderSerializer.new.serialize_to_json(Reader.find_by!(card_number: params[:card_number]))
      end

      private

      def reader_params
        params.permit(:card_number, :name, :email)
      end
    end
  end
end
