// Compares CPU (1 thread, the plugin default) and DirectML inference, paced like a 60 fps video tick.
#include <windows.h>
#include <onnxruntime_cxx_api.h>
#include <dml_provider_factory.h>

#include <algorithm>
#include <chrono>
#include <cstdio>
#include <filesystem>
#include <string>
#include <thread>
#include <vector>

static double processCpuMs()
{
	FILETIME creation, exit, kernel, user;
	GetProcessTimes(GetCurrentProcess(), &creation, &exit, &kernel, &user);
	const auto toMs = [](const FILETIME &t) {
		return ((static_cast<unsigned long long>(t.dwHighDateTime) << 32) | t.dwLowDateTime) / 10000.0;
	};
	return toMs(kernel) + toMs(user);
}

static void run(Ort::Env &env, const std::filesystem::path &model, bool useDml)
{
	Ort::SessionOptions options;
	options.SetGraphOptimizationLevel(GraphOptimizationLevel::ORT_ENABLE_ALL);
	if (useDml) {
		options.DisableMemPattern();
		options.SetExecutionMode(ExecutionMode::ORT_SEQUENTIAL);
		Ort::ThrowOnError(OrtSessionOptionsAppendExecutionProvider_DML(options, 0));
	} else {
		options.SetInterOpNumThreads(1);
		options.SetIntraOpNumThreads(1);
	}
	Ort::Session session(env, model.c_str(), options);

	Ort::AllocatorWithDefaultOptions allocator;
	Ort::MemoryInfo memory = Ort::MemoryInfo::CreateCpu(OrtDeviceAllocator, OrtMemTypeDefault);
	std::vector<Ort::AllocatedStringPtr> names;
	std::vector<const char *> inputNames, outputNames;
	std::vector<std::vector<float>> buffers;
	std::vector<Ort::Value> inputs;

	for (size_t i = 0; i < session.GetInputCount(); i++) {
		auto shape = session.GetInputTypeInfo(i).GetTensorTypeAndShapeInfo().GetShape();
		size_t count = 1;
		for (auto &dim : shape) {
			dim = std::max<int64_t>(dim, 1);
			count *= static_cast<size_t>(dim);
		}
		buffers.emplace_back(count, 0.5f);
		inputs.push_back(Ort::Value::CreateTensor<float>(memory, buffers.back().data(), count, shape.data(),
								 shape.size()));
		names.push_back(session.GetInputNameAllocated(i, allocator));
		inputNames.push_back(names.back().get());
	}
	for (size_t i = 0; i < session.GetOutputCount(); i++) {
		names.push_back(session.GetOutputNameAllocated(i, allocator));
		outputNames.push_back(names.back().get());
	}

	const auto infer = [&] {
		session.Run(Ort::RunOptions{nullptr}, inputNames.data(), inputs.data(), inputs.size(),
			    outputNames.data(), outputNames.size());
	};
	for (int i = 0; i < 20; i++) {
		infer();
	}

	std::vector<double> times;
	const double cpuStart = processCpuMs();
	auto next = std::chrono::steady_clock::now();
	for (int i = 0; i < 600; i++) {
		const auto start = std::chrono::steady_clock::now();
		infer();
		times.push_back(
			std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - start).count());
		next += std::chrono::microseconds(16667);
		std::this_thread::sleep_until(next);
	}
	const double cpuPerFrame = (processCpuMs() - cpuStart) / times.size();

	std::sort(times.begin(), times.end());
	std::printf("%-55s %-4s median %6.2f ms   p95 %6.2f ms   cpu/frame %6.2f ms\n",
		    model.filename().string().c_str(), useDml ? "DML" : "CPU", times[times.size() / 2],
		    times[times.size() * 95 / 100], cpuPerFrame);
	std::fflush(stdout);
}

int wmain(int argc, wchar_t **argv)
{
	Ort::Env env(ORT_LOGGING_LEVEL_ERROR, "bench");
	for (int i = 1; i < argc; i++) {
		for (bool useDml : {false, true}) {
			try {
				run(env, argv[i], useDml);
			} catch (const std::exception &e) {
				std::printf("%ls %s failed: %s\n", argv[i], useDml ? "DML" : "CPU", e.what());
			}
		}
	}
	return 0;
}
