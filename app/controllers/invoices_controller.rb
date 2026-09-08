# Invoices an account sends to its own clients. Anyone in the account can
# write and send them, members included.
class InvoicesController < ApplicationController
  before_action :set_invoice, only: %i[show deliver]

  def index
    @invoices = current_account.invoices.includes(:line_items).order(created_at: :desc)
  end

  def show
    respond_to do |format|
      format.html
      format.pdf do
        send_data InvoicePdf.new(@invoice).render,
          filename: "#{@invoice.number}.pdf", type: "application/pdf", disposition: "inline"
      end
    end
  end

  def new
    @invoice = current_account.invoices.new(issued_on: Date.current)
    1.upto(5) { |position| @invoice.line_items.build(position:) }
  end

  def create
    @invoice = current_account.invoices.new(invoice_params)

    if @invoice.save
      redirect_to @invoice, notice: "Saved #{@invoice.number} as a draft."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def deliver
    if @invoice.client_email.blank?
      redirect_to @invoice, alert: "Add the client's email address before sending."
    else
      @invoice.deliver!
      redirect_to @invoice, notice: "Sent #{@invoice.number} to #{@invoice.client_email}."
    end
  end

  private
    def set_invoice
      @invoice = current_account.invoices.find(params[:id])
    end

    def invoice_params
      params.require(:invoice).permit(:client_name, :client_email, :issued_on, :due_on, :discount_percent, :notes,
        line_items_attributes: %i[id position description amount _destroy])
    end
end
