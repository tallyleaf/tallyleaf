# The account's team. Everyone can see who is on it; owners and billing
# admins add and remove people, since each person is a paid seat.
class MembershipsController < ApplicationController
  before_action :require_people_access, only: %i[create destroy]

  def index
    @memberships = current_account.memberships.includes(:user).order(:created_at)
  end

  def create
    unless current_account.seats_available?
      redirect_to memberships_path, alert: "Your plan allows #{current_account.seat_limit} seats. Upgrade to add more people."
      return
    end

    if membership_params[:role] == "owner" && !current_membership.owner?
      redirect_to memberships_path, alert: "Only an owner can add another owner."
      return
    end

    user = User.find_or_create_by!(email: membership_params[:email]) do |new_user|
      new_user.name = membership_params[:name]
      new_user.password = SecureRandom.base58(24)
    end
    current_account.memberships.create!(user:, role: membership_params[:role])

    redirect_to memberships_path, notice: "#{user.name} has been added."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to memberships_path, alert: error.record.errors.full_messages.to_sentence
  end

  def destroy
    membership = current_account.memberships.find(params[:id])

    if membership.owner? && current_account.memberships.owner.count == 1
      redirect_to memberships_path, alert: "An account needs at least one owner."
    else
      membership.destroy!
      redirect_to memberships_path, notice: "#{membership.user.name} has been removed."
    end
  end

  private
    def require_people_access
      return if current_membership.billing_access?

      redirect_to memberships_path, alert: "Only owners and billing admins can add or remove people."
    end

    def membership_params
      params.expect(membership: %i[name email role])
    end
end
