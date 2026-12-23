echo
python --version
echo

nvcc --version
gcc --version | head -n 1
cmake --version | head -n 1
echo


echo "-------------torch---------------"
pip list | grep "torch"
echo

echo "-------------onnx---------------"
pip list | grep "onnx"
echo

echo "-------------agent---------------"
pip list | grep -E "qwen|llava|vllm|swift|attn|transformers|langchain|lmdeploy"
echo

echo "-------------mmdetection/mmseg---------------"
pip list | grep "mm"
echo

echo "-------------sam---------------"
pip list | grep -E "sam|anything"
echo


echo "-------------DeepSpeed / Train-------------"
pip list | grep -E "deepspeed|accelerate|peft|trl"
echo

echo "-------------Quantization-------------"
pip list | grep -E "bitsandbytes|autoawq|gptq|optimum"
echo

# echo "-------------Triton / CUDA Libs-------------"
# pip list | grep -E "triton|nvidia"
# echo

echo "-------------Tokenizer / Serialization-------------"
pip list | grep -E "tokenizers|sentencepiece|tiktoken|protobuf"
echo

echo "-------------Vision / Image Base-------------"
pip list | grep -E "opencv|pillow|timm"
echo

echo "-------------Serving & Framework-------------"
pip list | grep -E "fastapi|uvicorn|pydantic"
echo

echo "-------------System Compiler / CUDA Runtime-------------"
python3 -c "import torch; print('PyTorch CUDA Version:', torch.version.cuda); print('NCCL Version:', torch.cuda.nccl.version() if hasattr(torch.cuda, 'nccl') else 'N/A')"
echo