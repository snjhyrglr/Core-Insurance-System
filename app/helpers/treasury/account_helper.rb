module Treasury::AccountHelper
  def download_csv_path(account)
    case account.class.name
    when Treasury::Account
      traesury_account_path(download_csv: 'true', date_from: params[:date_from], date_to: params[:date_to])
    when Treasury::PfrsAccount
      traesury_pfrs_account_path(download_csv: 'true', date_from: params[:date_from], date_to: params[:date_to])
    end
  end

  def download_pdf_path(account)
    case account.class.name
    when Treasury::Account
      traesury_account_path(download_pdf: 'true', date_from: params[:date_from], date_to: params[:date_to])
    when Treasury::PfrsAccount
      traesury_pfrs_account_path(download_pdf: 'true', date_from: params[:date_from], date_to: params[:date_to])
    end
  end
end
