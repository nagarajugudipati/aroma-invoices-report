identification division.
program-id. aroma-invoices.

environment division.
input-output section.
file-control.
    select customer-source assign to "sample/customers.txt"
        organization is line sequential file status is source-status.
    select customer-index assign to "customers.idx"
        organization is indexed access mode is dynamic
        record key is customer-id file status is customer-status.
    select invoice-source assign to "sample/invoices.txt"
        organization is line sequential file status is source-status.
    select invoice-index assign to "invoices.idx"
        organization is indexed access mode is dynamic
        record key is invoice-id file status is invoice-status.
    select sort-work assign to sortwork.
    select report-file assign to "aroma-report.txt"
        organization is line sequential file status is report-status.

data division.
file section.
fd customer-source
    record is varying in size from 1 to 256 depending on input-width.
01 customer-line pic x(256).
fd customer-index.
01 customer-record.
   05 customer-id pic x(6).
   05 customer-name pic x(30).
fd invoice-source
    record is varying in size from 1 to 256 depending on input-width.
01 invoice-line pic x(256).
fd invoice-index.
01 invoice-record.
   05 invoice-id pic x(8).
   05 invoice-customer pic x(6).
   05 invoice-amount pic 9(9)v99.
   05 invoice-paid pic x.
sd sort-work.
01 sort-record.
   05 sort-name       pic x(30).
   05 sort-customer   pic x(6).
   05 sort-invoice    pic x(8).
   05 sort-amount     pic 9(9)v99.

fd report-file report is invoice-report.

working-storage section.
01 customer-status pic xx.
01 invoice-status pic xx.
01 source-status pic xx.
01 report-status pic xx.
01 io-status pic xx.
01 error-file pic x(32).
01 input-width binary-long.
01 line-number pic 9(7).
01 sort-finished pic 9 value 0.
01 has-customer pic 9 value 0.
01 current-customer pic x(6).
01 current-name pic x(30).
01 current-invoice pic x(8).
01 current-amount pic 9(9)v99.
01 customer-total pic 9(15)v99 value 0.
01 grand-total pic 9(15)v99 value 0.

report section.
rd invoice-report.
01 report-title type report heading.
   05 line plus 1.
      10 column 1 pic x(26) value "AROMA OUTSTANDING INVOICES".
01 customer-title type detail.
   05 line plus 1.
      10 column 1 pic x(8) value "Customer".
      10 column 10 pic x(30) source current-name.
      10 column 41 pic x(6) source current-customer.
01 invoice-detail type detail.
   05 line plus 1.
      10 column 3 pic x(8) source current-invoice.
      10 column 13 pic x value "$".
      10 column 14 pic 9(9).99 source current-amount.
01 subtotal-line type detail.
   05 line plus 1.
      10 column 3 pic x(8) value "Subtotal".
      10 column 13 pic x value "$".
      10 column 14 pic 9(15).99 source customer-total.
01 total-line type detail.
   05 line plus 1.
      10 column 1 pic x(11) value "Grand total".
      10 column 13 pic x value "$".
      10 column 14 pic 9(15).99 source grand-total.

procedure division.
main.
    perform load-customers
    perform load-invoices
    sort sort-work on ascending key sort-name sort-customer sort-invoice
        input procedure collect-unpaid
        output procedure render-report
    if sort-return not = 0
        display "Invoice sort failed" upon syserr
        move 1 to return-code
        stop run
    end-if
    move 0 to return-code
    goback.

load-customers.
    move "customers.txt" to error-file
    open input customer-source
    move source-status to io-status
    perform require-success
    open output customer-index
    move "customers.idx" to error-file
    move customer-status to io-status
    perform require-success
    move 0 to line-number
    perform until source-status = "10"
        read customer-source
        evaluate source-status
            when "10" continue
            when "00"
                add 1 to line-number
                perform save-customer
            when other
                move "customers.txt" to error-file
                move source-status to io-status
                perform require-success
        end-evaluate
    end-perform
    close customer-source
    move "customers.txt" to error-file
    move source-status to io-status
    perform require-success
    close customer-index
    move "customers.idx" to error-file
    move customer-status to io-status
    perform require-success.

save-customer.
    move customer-line to customer-record
    if input-width not = 36 or customer-name = spaces or customer-id = spaces
        display "customers.txt line " line-number
            ": invalid record" upon syserr
        move 1 to return-code
        stop run
    end-if
    write customer-record
    if customer-status = "22"
        display "customers.txt line " line-number
            ": duplicate ID " customer-id upon syserr
        move 1 to return-code
        stop run
    end-if
    move "customers.idx" to error-file
    move customer-status to io-status
    perform require-success.

load-invoices.
    move "invoices.txt" to error-file
    open input invoice-source
    move source-status to io-status
    perform require-success
    open output invoice-index
    move "invoices.idx" to error-file
    move invoice-status to io-status
    perform require-success
    move 0 to line-number
    perform until source-status = "10"
        read invoice-source
        evaluate source-status
            when "10" continue
            when "00"
                add 1 to line-number
                perform save-invoice
            when other
                move "invoices.txt" to error-file
                move source-status to io-status
                perform require-success
        end-evaluate
    end-perform
    close invoice-source
    move "invoices.txt" to error-file
    move source-status to io-status
    perform require-success
    close invoice-index
    move "invoices.idx" to error-file
    move invoice-status to io-status
    perform require-success.

save-invoice.
    move invoice-line to invoice-record
    if input-width not = 26 or invoice-id = spaces or invoice-customer = spaces
                or invoice-amount is not numeric
                or (invoice-paid not = "Y" and invoice-paid not = "N")
        display "invoices.txt line " line-number
            ": invalid record" upon syserr
        move 1 to return-code
        stop run
    end-if
    write invoice-record
    if invoice-status = "22"
        display "invoices.txt line " line-number
            ": duplicate ID " invoice-id upon syserr
        move 1 to return-code
        stop run
    end-if
    move "invoices.idx" to error-file
    move invoice-status to io-status
    perform require-success.

collect-unpaid.
    open input customer-index
    move "customers.idx" to error-file
    move customer-status to io-status
    perform require-success
    open input invoice-index
    move "invoices.idx" to error-file
    move invoice-status to io-status
    perform require-success
    perform until invoice-status = "10"
        read invoice-index next record
        evaluate invoice-status
            when "00" perform collect-invoice
            when "10" continue
            when other
                move "invoices.idx" to error-file
                move invoice-status to io-status
                perform require-success
        end-evaluate
    end-perform
    close invoice-index
    move "invoices.idx" to error-file
    move invoice-status to io-status
    perform require-success
    close customer-index
    move "customers.idx" to error-file
    move customer-status to io-status
    perform require-success.

collect-invoice.
    move invoice-customer to customer-id
    read customer-index key is customer-id
    if customer-status = "23"
        display "Invoice " invoice-id " has unknown customer "
            invoice-customer upon syserr
        move 1 to return-code
        stop run
    end-if
    move "customers.idx" to error-file
    move customer-status to io-status
    perform require-success
    if invoice-paid = "N"
        move customer-name to sort-name
        move customer-id to sort-customer
        move invoice-id to sort-invoice
        move invoice-amount to sort-amount
        release sort-record
    end-if.

render-report.
    open output report-file
    perform check-report
    initiate invoice-report
    perform until sort-finished = 1
        return sort-work
            at end move 1 to sort-finished
            not at end perform render-invoice
        end-return
    end-perform
    if has-customer = 1
        generate subtotal-line
        perform check-report
    end-if
    generate total-line
    perform check-report
    terminate invoice-report
    perform check-report
    close report-file
    perform check-report.

render-invoice.
    if has-customer = 0 or sort-customer not = current-customer
        if has-customer = 1
            generate subtotal-line
            perform check-report
        end-if
        move 1 to has-customer
        move sort-customer to current-customer
        move sort-name to current-name
        move 0 to customer-total
        generate customer-title
        perform check-report
    end-if
    move sort-invoice to current-invoice
    move sort-amount to current-amount
    generate invoice-detail
    perform check-report
    add current-amount to customer-total grand-total
        on size error
            display "Outstanding total exceeds report capacity"
                upon syserr
            move 1 to return-code
            stop run
    end-add.

check-report.
    move "aroma-report.txt" to error-file
    move report-status to io-status
    perform require-success.

require-success.
    if io-status not = "00"
        display function trim(error-file) ": file status " io-status
            upon syserr
        move 1 to return-code
        stop run
    end-if.
