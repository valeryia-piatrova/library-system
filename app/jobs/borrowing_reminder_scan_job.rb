class BorrowingReminderScanJob < ApplicationJob
  queue_as :default
  retry_on StandardError, wait: 5.minutes, attempts: 3

  def self.perform_if_missed
    perform_later if Time.current.hour >= 9 && !enqueued_today?
  end

  def self.enqueued_today?
    SolidQueue::Job.where(class_name: name, created_at: Time.zone.today.all_day).exists?
  end

  def perform
    logger.info("Reminder scan started")

    due = Borrowing.to_remind.pluck(:reader_id, :id).group_by(&:first)
    ActiveJob.perform_all_later(due.map { |reader_id, rows| BorrowingReminderJob.new(reader_id, rows.map(&:last)) })

    logger.info("Reminder scan finished: #{due.size} readers, #{due.values.sum(&:size)} loans")
  end
end
