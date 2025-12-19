Name:           proxy-api
Version:        1.0.0
Release:        1%{?dist}
Summary:        Proxy API with Redis caching layer

License:        MIT
URL:            https://github.com/example/cache-layer-app

BuildArch:      noarch
Requires:       python3 >= 3.6
Requires:       python3-pip

%description
Flask-based proxy API that provides caching layer using Redis.
Forwards requests to Backend API and caches responses.

Endpoints:
  - GET /user?id=X - Get user by ID (with caching)
  - GET /health - Health check
  - POST /cache/flush - Flush cache

%prep
# Nothing to prepare

%build
# Nothing to build

%install
# Create directories
mkdir -p %{buildroot}/opt/proxy-api
mkdir -p %{buildroot}/etc/proxy-api
mkdir -p %{buildroot}/var/log/proxy-api
mkdir -p %{buildroot}%{_unitdir}

# Copy files
cp %{_sourcedir}/app.py %{buildroot}/opt/proxy-api/
cp %{_sourcedir}/requirements.txt %{buildroot}/opt/proxy-api/
cp %{_sourcedir}/proxy-api.env %{buildroot}/etc/proxy-api/
cp %{_sourcedir}/proxy-api.service %{buildroot}%{_unitdir}/

%pre
# Create system user if not exists
getent group proxy-api >/dev/null || groupadd -r proxy-api
getent passwd proxy-api >/dev/null || \
    useradd -r -g proxy-api -d /opt/proxy-api -s /sbin/nologin \
    -c "Proxy API Service" proxy-api
exit 0

%post
# Install Python dependencies
pip3 install -r /opt/proxy-api/requirements.txt --quiet

# Set permissions
chown -R proxy-api:proxy-api /opt/proxy-api
chown -R proxy-api:proxy-api /var/log/proxy-api
chown -R proxy-api:proxy-api /etc/proxy-api

# Enable service
systemctl daemon-reload
systemctl enable proxy-api

echo "Proxy API installed. Configure /etc/proxy-api/proxy-api.env and run:"
echo "  sudo systemctl start proxy-api"

%preun
# Stop service before uninstall
if [ $1 -eq 0 ]; then
    systemctl stop proxy-api || true
    systemctl disable proxy-api || true
fi

%files
%dir /opt/proxy-api
/opt/proxy-api/app.py
/opt/proxy-api/requirements.txt
%config(noreplace) /etc/proxy-api/proxy-api.env
%{_unitdir}/proxy-api.service
%dir /var/log/proxy-api

%changelog
* Thu Dec 11 2024 DevOps Team <devops@example.com> - 1.0.0-1
- Initial package release

