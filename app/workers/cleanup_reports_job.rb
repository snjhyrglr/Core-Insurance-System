require 'sidekiq-scheduler'

class CleanupReportsJob
  include Sidekiq::Job

  def perform
    cleanup_path = Rails.root.join('public/uploads/employee')

    return unless Dir.exist?(cleanup_path)

    Rails.logger.info "Starting cleanup of report files older than 5 days in #{cleanup_path}"

    deleted_count = 0
    total_size_freed = 0
    deleted_report_ids = []

    # Find all files older than 5 days
    Dir.glob(File.join(cleanup_path, '**', '*')).each do |file_path|
      next unless File.file?(file_path)

      if File.mtime(file_path) < 5.days.ago
        file_size = File.size(file_path)

        # Get the relative path for database lookup
        relative_path = file_path.gsub(Rails.root.to_s, '')

        begin
          File.delete(file_path)
          deleted_count += 1
          total_size_freed += file_size
          Rails.logger.info "Deleted: #{file_path}"

          # Find and collect Report records that reference this file
          reports_to_delete = Report.where(file_path: relative_path)
          deleted_report_ids.concat(reports_to_delete.pluck(:id))

        rescue => e
          Rails.logger.error "Failed to delete #{file_path}: #{e.message}"
        end
      end
    end

    # Clean up empty directories
    cleanup_empty_directories(cleanup_path)

    # Delete corresponding Report records
    cleanup_database_records(deleted_report_ids)

    # Always clean up orphaned reports, regardless of file deletions
    cleanup_orphaned_reports

    Rails.logger.info "Cleanup completed: #{deleted_count} files deleted, #{(total_size_freed / 1024.0 / 1024.0).round(2)} MB freed"
  end

  private

  def cleanup_empty_directories(path)
    Dir.glob(File.join(path, '**', '*')).select { |d| File.directory?(d) }.each do |dir|
      begin
        Dir.rmdir(dir) if Dir.empty?(dir)
        Rails.logger.info "Removed empty directory: #{dir}"
      rescue Errno::ENOTEMPTY, Errno::ENOENT
        # Directory not empty or doesn't exist, ignore
      rescue => e
        Rails.logger.error "Failed to remove directory #{dir}: #{e.message}"
      end
    end
  end

  def cleanup_database_records(report_ids)
    return if report_ids.empty?

    deleted_reports_count = Report.where(id: report_ids).delete_all
    Rails.logger.info "Deleted #{deleted_reports_count} report records from database (IDs: #{report_ids.join(', ')})"
  end

  def cleanup_orphaned_reports
    orphaned_count = 0

    Report.where('created_at < ?', 5.days.ago).find_each do |report|
      next if report.file_path.blank?

      full_path = Rails.root.join(report.file_path.gsub(/^\//, ''))

      unless File.exist?(full_path)
        report.destroy
        orphaned_count += 1
        Rails.logger.info "Deleted orphaned report record ID #{report.id} (file not found: #{report.file_path})"
      end
    end

    Rails.logger.info "Cleaned up #{orphaned_count} orphaned report records" if orphaned_count > 0
  end
end
