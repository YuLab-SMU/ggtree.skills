FROM bioconductor/bioconductor_docker:RELEASE_3_21 AS rbase
USER root
WORKDIR /opt/ggtree
COPY mcp/R-sources.csv mcp/install.R ./mcp/
COPY .cache/ .cache/
RUN Rscript --vanilla mcp/install.R && rm -rf .cache

FROM rbase
ENV PATH=/opt/venv/bin:$PATH GGTREE_OUT=/evidence PYTHONUNBUFFERED=1
COPY mcp/requirements.txt ./
ARG OFFLINE=0
RUN --mount=type=bind,source=mcp/wheels,target=/wheels python3 -m venv /opt/venv && PIP_NO_INDEX=$OFFLINE pip install --find-links=/wheels --no-cache-dir -r requirements.txt
RUN mkdir /evidence && chown 1000:1000 /evidence
COPY R/ R/
COPY skills/ skills/
COPY mcp/server.py mcp/worker.py mcp/
COPY examples/ examples/
USER 1000:1000
ENTRYPOINT ["python","mcp/server.py"]
