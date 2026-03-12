require "sinatra"
require "json"
require_relative "my_user_model"

$refresh_flag = false

set :bind, "0.0.0.0"
set :port, 8080
enable :sessions

helpers do
  def scrub_sensitive_data(data)
    if data.nil?
      return nil
    else
      info = data.is_a?(Hash) ? data : data.to_hash
      info.delete(:password)
      info.delete("password")
      return info
    end
  end
end


get "/" do
  dataset = User.all
  if dataset.nil?
    dataset = []
  end

  table_content = dataset.map do |item|
    "<tr><td>#{item.firstname}</td><td>#{item.lastname}</td><td>#{item.age}</td><td>#{item.email}</td></tr>"
  end.join

  return File.read("views/index.html").gsub("</table>", "#{table_content}</table>")
end


get "/users" do
  raw_list = User.all
  if raw_list.nil?
    raw_list = []
  end

  processed_list = raw_list.compact.map do |entry|
    scrub_sensitive_data(entry)
  end

  response_body = processed_list.to_json

  if $refresh_flag == false
    content_type :json
  else
    $refresh_flag = false
  end

  return response_body
end


post "/users" do
  new_record = User.create(
    firstname: params[:firstname],
    lastname:  params[:lastname],
    age:       params[:age],
    password:  params[:password],
    email:     params[:email]
  )

  if new_record.nil?
    halt 500
  else
    return scrub_sensitive_data(new_record).to_json
  end
end


post "/sign_in" do
  authenticated_user = User.filter_password(params[:email], params[:password])

  if authenticated_user.nil?
    halt 401
  else
    session[:user_id] = authenticated_user.id
    return scrub_sensitive_data(authenticated_user).to_json
  end
end


put "/users" do
  if session[:user_id].nil?
    halt 401
  else
    updated_record = User.update(
      session[:user_id],
      "password",
      params[:password]
    )

    if updated_record.nil?
      halt 404
    else
      return scrub_sensitive_data(updated_record).to_json
    end
  end
end


delete "/sign_out" do
  if session[:user_id].nil?
    halt 401
  else
    session.clear
    status 204
    return ""
  end
end


delete "/users" do
  if session[:user_id].nil?
    halt 401
  else
    User.destroy(session[:user_id])
    session.clear
    $refresh_flag = true
    status 204
    return ""
  end
end