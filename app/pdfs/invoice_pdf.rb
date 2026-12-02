# The invoice as a PDF: attached to the email the client receives, and
# downloadable from the invoice page. Same lines and figures as the page.
class InvoicePdf
  include ActionView::Helpers::NumberHelper

  def initialize(invoice)
    @invoice = invoice
  end

  def render
    pdf = Prawn::Document.new(page_size: "LETTER", margin: 54, info: { Title: "Invoice #{@invoice.number}" })
    header(pdf)
    lines(pdf)
    totals(pdf)
    notes(pdf)
    pdf.render
  end

  private
    def header(pdf)
      pdf.text @invoice.account.name, size: 18, style: :bold
      pdf.move_down 12
      pdf.text "Invoice #{@invoice.number}", size: 12, style: :bold
      pdf.text "Billed to #{@invoice.client_name}"
      pdf.text "Issued #{@invoice.issued_on.to_fs(:long)}" if @invoice.issued_on
      pdf.text "Due #{@invoice.due_on.to_fs(:long)}" if @invoice.due_on
      pdf.move_down 24
    end

    def lines(pdf)
      rows = [ line_headings ] + @invoice.line_items.map { |line| line_row(line) }

      pdf.table(rows, header: true, width: pdf.bounds.width, cell_style: { borders: [ :bottom ], padding: [ 6, 4 ] }) do |table|
        table.row(0).font_style = :bold
        table.columns(1..-1).align = :right
      end
    end

    # With a discount, each line also shows its amount after it (#418).
    def line_headings
      headings = [ "Description", "Amount" ]
      headings << "After #{discount_label} discount" if @invoice.discounted?
      headings
    end

    def line_row(line)
      cells = [ line.description, money(line.amount) ]
      cells << money(line.net_amount) if @invoice.discounted?
      cells
    end

    def totals(pdf)
      rows = [ [ "Subtotal", money(@invoice.subtotal) ] ]
      rows << [ "Discount (#{discount_label})", "-#{money(@invoice.discount_total)}" ] if @invoice.discounted?
      rows << [ "Total", money(@invoice.total) ]

      pdf.move_down 12
      pdf.table(rows, position: :right, cell_style: { borders: [], padding: [ 3, 4 ] }) do |table|
        table.column(1).align = :right
        table.row(-1).font_style = :bold
      end
    end

    def notes(pdf)
      return if @invoice.notes.blank?

      pdf.move_down 24
      pdf.text @invoice.notes, size: 10
    end

    def discount_label
      number_to_percentage(@invoice.discount_percent, strip_insignificant_zeros: true)
    end

    def money(amount)
      number_to_currency(amount)
    end
end
