class SessionsController < ApplicationController
  skip_before_action :require_sign_in

  rate_limit to: 10, within: 3.minutes, only: :create,
    with: -> { redirect_to new_session_path, alert: "Too many attempts. Try again in a few minutes." }

  def new
  end

  def create
    user = User.authenticate_by(email: params[:email], password: params[:password])
    membership = user && (user.memberships.find_by(account_id: params[:account_id]) || user.memberships.first)

    if membership
      reset_session
      session[:user_id] = user.id
      session[:account_id] = membership.account_id
      redirect_to root_path
    else
      redirect_to new_session_path, alert: "That email and password don't match."
    end
  end

  def destroy
    reset_session
    redirect_to new_session_path
  end
end
