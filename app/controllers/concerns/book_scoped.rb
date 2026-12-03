module BookScoped
  extend ActiveSupport::Concern

  included do
    before_action :set_book
  end

  private

  def set_book
    @book = Book.find_by!(serial_number: params[:book_serial_number])
  end
end
