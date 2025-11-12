FROM centos:7

LABEL maintainer="liyajun917@hotmail.com"

ENV TZ=Asia/Shanghai
# for compatiability purpose
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone
ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8

RUN curl -o /etc/yum.repos.d/CentOS-Base.repo http://mirrors.aliyun.com/repo/Centos-7.repo && \
    curl -o /etc/yum.repos.d/epel.repo https://mirrors.aliyun.com/repo/epel-7.repo && \
    yum clean all && \
    yum makecache && \
    yum install -y \
        wget \
        curl \
        iproute \
        sudo \
        procps \
        which \
        lsof \
        vim \
        tar \
        gzip

RUN yum install -y openssh-server && \
    mkdir -p /var/run/sshd && \
    #echo "root:password" |  chpasswd && \
    #sed -i 's/#*PermitRootLogin prohibit-password/PermitRootLogin yes/g' /etc/ssh/sshd_config && \
    #sed -i 's/#*PasswordAuthentication no/PasswordAuthentication yes/g' /etc/ssh/sshd_config && \
    ssh-keygen -A

RUN yum install -y python36 python36-pip || \
    yum install -y python3 python3-pip

RUN yum clean all && rm -rf /var/cache/yum

COPY clickhouse-common-static-25.10.1.3832.x86_64.rpm /tmp/
COPY clickhouse-server-25.10.1.3832.x86_64.rpm /tmp/
COPY clickhouse-client-25.10.1.3832.x86_64.rpm /tmp/
RUN rpm -ivh /tmp/clickhouse-common-static-25.10.1.3832.x86_64.rpm && \
    rpm -ivh /tmp/clickhouse-server-25.10.1.3832.x86_64.rpm && \
    rpm -ivh /tmp/clickhouse-client-25.10.1.3832.x86_64.rpm && \
    rm -f /tmp/*.rpm

RUN mkdir -p /data/clickhouse/{data,tmp,log} && \
    mkdir -p /data/clickhouse/run/clickhouse-server && \
    chown -R clickhouse:clickhouse /data/clickhouse && \
    chmod -R 755 /data/clickhouse

# config clickhouse
RUN \
# backup
cp /etc/clickhouse-server/config.xml /etc/clickhouse-server/config.xml.bak && \

# modify paths
sed -i 's|<tmp_path>/var/lib/clickhouse/tmp/</tmp_path>|<tmp_path>/data/clickhouse/tmp/</tmp_path>|' /etc/clickhouse-server/config.xml && \
sed -i 's|<log>/var/log/clickhouse-server/clickhouse-server.log</log>|<log>/data/clickhouse/log/clickhouse-server.log</log>|' /etc/clickhouse-server/config.xml && \
sed -i 's|<errorlog>/var/log/clickhouse-server/clickhouse-server.err.log</errorlog>|<errorlog>/data/clickhouse/log/clickhouse-server.err.log</errorlog>|' /etc/clickhouse-server/config.xml && \

# modify timezone
if grep -q "<timezone>.*</timezone>" /etc/clickhouse-server/config.xml; then \
    sed -i 's|<timezone>.*</timezone>|<timezone>Asia/Shanghai</timezone>|g' /etc/clickhouse-server/config.xml; \
else \
    sed -i '/<logger>/a \    <timezone>Asia/Shanghai</timezone>' /etc/clickhouse-server/config.xml; \
fi && \

# enable remote connection
if ! grep -q "<listen_host>0.0.0.0</listen_host>" /etc/clickhouse-server/config.xml; then \
    sed -i '/<listen_host>::<\/listen_host>/a \    <listen_host>0.0.0.0</listen_host>' /etc/clickhouse-server/config.xml ||  \
    sed -i '/<ip>::<\/ip>/i \    <listen_host>0.0.0.0</listen_host>' /etc/clickhouse-server/config.xml || \
    echo "<listen_host>0.0.0.0</listen_host>" >> /etc/clickhouse-server/config.xml; \
fi && \

# modify password to goome
sed -i 's|<ip>::/0</ip>|<ip>::/1</ip>\n<ip>127.0.0.1</ip>|' /etc/clickhouse-server/users.xml && \
sed -i 's|<password></password>|<password>goome</password>|' /etc/clickhouse-server/users.xml
# ports
EXPOSE 8123
EXPOSE 9000

COPY start.sh /start.sh
RUN chmod +x /start.sh
CMD ["/start.sh"]

