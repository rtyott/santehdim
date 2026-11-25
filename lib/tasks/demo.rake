# Власний код: знімок поточних даних і фото для деплою на безкоштовний Render.
# Диск безкоштовного сервера тимчасовий, тому під час кожного запуску база й фото
# відновлюються з цього знімка (див. bin/docker-entrypoint).
#
#   bin/rails demo:snapshot   — зберегти поточну базу розробки й фото товарів у db/demo
namespace :demo do
  desc "Зберегти поточну базу й фото в db/demo для деплою"
  task snapshot: :environment do
    abort "Запускайте в режимі розробки (development)" unless Rails.env.development?

    dir = Rails.root.join("db/demo")
    FileUtils.rm_rf(dir)
    FileUtils.mkdir_p(dir.join("storage"))

    # Цілісна копія бази SQLite (VACUUM INTO безпечний навіть під час роботи сервера)
    database = dir.join("demo.sqlite3")
    ActiveRecord::Base.with_connection do |connection|
      connection.execute("VACUUM INTO #{connection.quote(database.to_s)}")
    end
    # Знімок буде продакшн-базою: інакше Rails вважатиме її базою розробки
    SQLite3::Database.new(database.to_s) do |db|
      db.execute("UPDATE ar_internal_metadata SET value = 'production' WHERE key = 'environment'")
    end

    # Лише ті файли Active Storage, на які посилаються записи в базі
    service = ActiveStorage::Blob.service
    copied = 0
    ActiveStorage::Blob.find_each do |blob|
      source = Pathname(service.path_for(blob.key))
      next unless source.exist?

      target = dir.join("storage", source.relative_path_from(Pathname(service.root)))
      FileUtils.mkdir_p(target.dirname)
      FileUtils.cp(source, target)
      copied += 1
    end

    size_mb = (Dir[dir.join("**/*")].sum { |f| File.file?(f) ? File.size(f) : 0 } / 1024.0 / 1024).round(1)
    puts "Знімок збережено в db/demo: #{Product.count} товарів, #{User.count} користувачів, " \
         "#{Order.count} замовлень, #{copied} фото (#{size_mb} МБ)."
    puts "Закомітьте папку db/demo, щоб ці дані з'явилися на сайті після деплою."
  end
end
