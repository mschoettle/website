# renovate: datasource=pypi depName=uv
ARG UV_VERSION=0.13.13
# renovate: datasource=python-version depName=python versioning=python
ARG PYTHON_VERSION=3.15
FROM ghcr.io/astral-sh/uv:${UV_VERSION}-python${PYTHON_VERSION}-alpine AS dependencies

RUN apk add --no-cache git pngquant cairo

WORKDIR /app

RUN --mount=type=bind,source=uv.lock,target=uv.lock \
    --mount=type=bind,source=pyproject.toml,target=pyproject.toml \
    uv sync --locked

# add venv to search path
ENV PATH=/app/.venv/bin:$PATH


# development server
FROM dependencies AS development

ENTRYPOINT [ "uv", "run", "zensical", "serve" ]


# build site
FROM dependencies AS build

ARG CI=true
ENV CI=${CI}
ARG STATS_WEBSITE_ID
ENV STATS_WEBSITE_ID=${STATS_WEBSITE_ID}

RUN if [[ -z "${STATS_WEBSITE_ID}" ]]; then echo "STATS_WEBSITE_ID missing"; exit 1; fi

COPY . .

# cache currently disabled
# see: https://zensical.org/docs/publish-your-site/#with-github-actions
RUN zensical build --clean --strict


# production
FROM joseluisq/static-web-server:2.44.3@sha256:ccf2d666ffe5f8ef2ec96bc40f07757605998c04b78f7d8fdb98a584dd4f5717

COPY deploy/sws.toml /sws.toml

COPY --from=build /app/site /public
