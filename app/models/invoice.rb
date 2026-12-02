# An invoice an account sends to one of its own clients.
class Invoice < ApplicationRecord
  STATUSES = %w[draft sent paid void].freeze

  belongs_to :account
  has_many :line_items, -> { order(:position) }, dependent: :destroy, inverse_of: :invoice

  accepts_nested_attributes_for :line_items, allow_destroy: true,
    reject_if: ->(attributes) { attributes[:description].blank? && attributes[:amount].blank? }

  enum :status, STATUSES.index_by(&:itself), default: "draft"

  validates :client_name, presence: true
  validates :client_email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :discount_percent, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }
  validates :number, uniqueness: { scope: :account_id }

  before_create :assign_number

  def subtotal
    line_items.sum(&:amount)
  end

  # 10% off is a rate of 0.1.
  def discount_rate
    discount_percent / 100
  end

  def discount_total
    (subtotal * discount_rate).round(2)
  end

  # Adds up the lines as shown, after the discount, so the total agrees with
  # the discounted amount beside each line (#418).
  def total
    (line_items.sum(&:net_amount) * (1 - discount_rate)).round(2)
  end

  def discounted?
    discount_percent.positive?
  end

  # Emails the invoice to the client, PDF attached, and marks it sent.
  def deliver!
    update!(status: "sent", issued_on: issued_on || Date.current, sent_at: Time.current)
    InvoiceMailer.issued(self).deliver_later
  end

  private
    def assign_number
      self.number = account.next_invoice_number!
    end
end
