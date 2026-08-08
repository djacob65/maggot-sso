local _M = {}

local cjson = require "cjson"
local resty_openidc = require "resty.openidc"

-- API access
local oidc1 = {
   discovery = "https://mydomain.fr:8443/realms/Maggot/.well-known/openid-configuration",
   client_id = "api-maggot",
   client_secret = "14RdoHCQhL9Zxm2kyD6WL9qkhY8gmrq7",
}

-- Web UI access
local oidc2 = {
   redirect_uri = "/maggot/redirect_uri",
   discovery = "https://mydomain.fr:8443/realms/Maggot/.well-known/openid-configuration",
   client_id = "maggot",
   client_secret = "aPuNlrBkDdqwBtwbEWP8Q304nIrj8LUf",
   redirect_uri_scheme = "https",
   scope = "openid email",
   logout_path = "/maggot/logout",
   redirect_after_logout_uri = "https://mydomain.fr:8443/realms/Maggot/protocol/openid-connect/logout?client_id=maggot",
   ip_name = "KEYCLOAK"
}

function _M.authenticate()
   if ngx.req.get_headers()["API-KEY"] ~= nil then
      local opts = {
         discovery = oidc1.discovery,
         client_id = oidc1.client_id,
         client_secret = oidc1.client_secret,
         session_contents = {id_token=true},
         ssl_verify = "no"
      }
      -- call bearer_jwt_verify for OAuth 2.0 JWT validation
      local res, err = require("resty.openidc").bearer_jwt_verify(opts)
      if err then
         ngx.status = 403
         ngx.exit(ngx.HTTP_FORBIDDEN)
      end
   else
      local opts = {
         redirect_uri_path = oidc2.redirect_uri_path,
         discovery = oidc2.discovery,
         client_id = oidc2.client_id,
         client_secret = oidc2.client_secret,
         scope = oidc2.scope,
         access_token_expires_leeway = 30,
         renew_access_token_on_expiry = true,
         redirect_uri_scheme = oidc2.redirect_uri_scheme",
         logout_path = oidc2.logout_path,
         revoke_tokens_on_logout = true,
         redirect_after_logout_uri = oidc2.redirect_after_logout_uri,
         redirect_after_logout_with_id_token_hint = false,
         session_contents = {id_token=true, access_token=true},
         session_store = shared_dict_session_store("session_cache_realm1"),
         ssl_verify = "no"
      }
      -- ngx.DEBUG = ngx.STDERR
      local res, err = resty_openidc.authenticate(opts,nil,nil,{name=opts.client_id, audience=opts.client_id})
      if err then
         ngx.status = 403
         ngx.exit(ngx.HTTP_FORBIDDEN)
      end
      local token = cjson.encode(res.id_token)
      -- ngx.log(ngx.STDERR,'Token : ' .. token)
      -- ngx.log(ngx.STDERR,'Acces_Token : ' .. res.access_token)
      ngx.req.set_header("Authorization", "Bearer " .. res.access_token)
      ngx.req.set_header("ID_Token", token)
      ngx.req.set_header("IP_NAME", oidc2.ip_name)
   end

end

return _M
