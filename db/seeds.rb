# Demo data for local development only — never seed a demo login into production.
return if Rails.env.production?

# Demo data: bin/rails db:seed  →  sign in as demo@example.com / password123
user = User.find_or_create_by!(email_address: "demo@example.com") do |u|
  u.name = "Osama Syed"
  u.password = "password123"
end

list = user.dua_lists.find_or_create_by!(title: "Umrah with Family") do |l|
  l.trip_type = "umrah"
  l.trip_date = Date.new(2026, 12, 20)
  l.return_date = Date.new(2026, 12, 30)
  l.message = "I'll make every dua I receive, insha'Allah. Please keep us in yours too."
end

[
  [ "Aunty Rubina", "rubina@example.com", "O Allah, grant my family good health and keep us united.", false ],
  [ nil, nil, "اللهم اغفر لي ولوالدي وارحمهما كما ربياني صغيرا", true ],
  [ "Bilal", nil, "Ya Allah, make my exams easy for me and grant me a job that pleases You.", false ],
  [ "Sara", "sara@example.com", "Please make dua that Allah blesses my marriage and grants us righteous children.", false ]
].each do |name, email, body, anon|
  list.dua_requests.find_or_create_by!(body:) do |r|
    r.submitter_name = name
    r.submitter_email = email
    r.anonymous = anon
  end
end

puts "Seeded. Sign in as demo@example.com / password123 — share page: /d/#{list.slug}"
