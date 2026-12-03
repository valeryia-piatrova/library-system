Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"

  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      resources :books, only: %i[index show create destroy], param: :serial_number, constraints: { serial_number: /\d{6}/ } do
        scope module: :books do
          resource :borrowing, only: :create, path: "borrow"
          resource :return, only: :create
        end
      end
      resources :readers, only: %i[create show], param: :card_number, constraints: { card_number: /\d{6}/ } do
        resources :borrowings, only: :index, module: :readers
      end
    end
  end
end
