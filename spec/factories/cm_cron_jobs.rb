FactoryBot.define do
  factory :ct_cron_job, class: "Catalyst::CronJob" do
    name { "Cron Job #{SecureRandom.hex(6)}" }
    command { 'echo test' }
    cron_string { '0 0 * * *' }
  end

  factory :ct_cron_job_log, class: "Catalyst::CronJobLog" do
    cron_job { association :ct_cron_job }
    status { :success }
    started_at { Time.current }
    completed_at { Time.current + 1.minute }
  end
end
