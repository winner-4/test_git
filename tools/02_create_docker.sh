#!/bin/bash
DOCKER_NAME=test
IMAGE_ID=b4f42c281236

docker stop ${DOCKER_NAME}
docker rm ${DOCKER_NAME}


# docker run --name ${DOCKER_NAME} \
#     --add-host pekshcsitd24676:10.144.1.233 \
#     --init \
#     --privileged \
#     --gpus all \
#     --net=host \
#     --uts=host \
#     --ipc=host \
#     --cap-add=SYS_ADMIN \
#     --ulimit=stack=67108864 \
#     --ulimit=memlock=-1 \
#     -v /data0/m00028512/workspace:/workspace \
#     -v /data0/m00028512/datasets:/workspace/datasets  \
#     -v /data0:/data0 \
#     -it im_env:v1 \
#     /bin/bash

# 35服务器
docker run -it --name ${DOCKER_NAME} \
        --privileged=true \
        --gpus all \
        -e NVIDIA_DISABLE_REQUIRE=1 \
        --shm-size 256G \
        -v /data0/m00028512/workspace:/workspace \
        -v /data0/m00028512/datasets:/workspace/datasets \
        -v /data0:/data0 \
        -v /home/m00028512:/home/m00028512 \
        --workdir /workspace \
        --network host \
        -e DOCKER_NAME="${DOCKER_NAME}" \
        ${IMAGE_ID} \
        bash --rcfile <(echo 'if [ -f /root/.bashrc ]; then . /root/.bashrc; fi; PS1="(${DOCKER_NAME}) ${PS1:-[\u@\h \W]\$ }"')


# 33服务器
# docker run -it \
#                --name ${DOCKER_NAME} \
        #        --gpus all \
        #        -e NVIDIA_DISABLE_REQUIRE=1 \
#                --shm-size 128G \
#                -v /opt/data/m00028512/12_data0_m0028512/m00028512/workspace:/workspace \
#                -v /opt/data/m00028512/12_data0_m0028512/m00028512/datasets:/workspace/datasets \
#                -v /opt/data/m00028512/194_35/workspace/software:/workspace/software \
#                -v /opt:/opt \
#                -v /opt/data/m00028512/194_35/workspace/MTKQuantize:/workspace/MTKQuantize \
#                --workdir /workspace \
#                --network host ${IMAGE_ID} \
#                bash
            #    -c "echo 'export PS1=\"(${DOCKER_NAME}) \$PS1\"' >> /root/.bashrc" \

# sed -i "s/^PS1='(ys_llava)/PS1='/" /root/.bashrc
# source /root/.bashrc
