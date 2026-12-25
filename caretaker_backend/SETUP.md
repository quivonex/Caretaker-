# Caretaker backend setup

## Static files

Run:

```bash
python manage.py collectstatic --no-input
```

The files are written to `staticfiles/` (`STATIC_ROOT`). Configure nginx
to serve that directory at `/static/`, for example:

```nginx
location /static/ {
    alias /srv/caretaker/caretaker_backend/staticfiles/;
}
```

The nginx worker must have read access to the directory. Keep Django
`DEBUG=False` when nginx serves static files.
