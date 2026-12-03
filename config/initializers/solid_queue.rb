SolidQueue.on_start do
  Rails.logger.info("Worker started")
  BorrowingReminderScanJob.perform_if_missed
end

SolidQueue.on_stop { Rails.logger.info("Worker stopping") }
