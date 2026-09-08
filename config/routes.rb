Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]

  resources :invoices, only: %i[index show new create] do
    post :deliver, on: :member
  end

  resources :memberships, path: "team", only: %i[index create destroy]

  get "up" => "rails/health#show", as: :rails_health_check

  root "invoices#index"
end
