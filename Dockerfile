# Grounded Systems: Unprivileged Reference Playground
# Demonstrates running real service daemons (PostgreSQL, Nginx) completely
# unprivileged (zero root, zero sudo, zero daemon sockets).

FROM opensuse/leap:15.6

# Install bash, m4, make, git, and real service primitives
RUN zypper --non-interactive refresh && \
    zypper --non-interactive install --no-recommends \
        bash \
        m4 \
        make \
        git-core \
        curl \
        procps \
        postgresql-server \
        postgresql \
        nginx \
    && zypper clean --all

# Install environ reference tool directly from upstream
RUN git clone --depth 1 https://github.com/andrii-suse/environ.git /usr/src/environ && \
    make -C /usr/src/environ install && \
    rm -rf /usr/src/environ

# Switch to an unprivileged user to prove zero-sudo execution
RUN useradd -m -s /bin/bash dev
USER dev
WORKDIR /home/dev

# Default command launches interactive shell
CMD ["/bin/bash"]
