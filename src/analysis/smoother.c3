module tuner::analysis;
import std::math, std::sort;

const MAX_SMOOTHING = 64;

<* Moving average over the last values that were not outliers. *>
struct SmoothingBuffer
{
	float[MAX_SMOOTHING] values;
	int max_size;
	int index_zero;
	int size;
	float mean;
	int successive_outliers;
	float min_value, max_value, max_relative_deviation;
	int max_successive_outliers;
}

fn void SmoothingBuffer.clear(&self)
{
	self.index_zero = 0;
	self.size = 0;
	self.mean = 0;
	self.successive_outliers = 0;
}

fn void SmoothingBuffer.count_outlier(&self)
{
	if (++self.successive_outliers > self.max_successive_outliers) self.clear();
}

<* Returns false if `value` is an outlier. *>
fn bool SmoothingBuffer.append(&self, float value)
{
	if (self.max_size == 0) return false;
	float deviation = self.size == 0 ? 0 : math::abs(value - self.mean) / math::abs(self.mean);
	if (value < self.min_value || value > self.max_value || deviation > self.max_relative_deviation)
	{
		self.count_outlier();
		return false;
	}
	self.values[(self.index_zero + self.size) % self.max_size] = value;
	if (self.size == self.max_size)
	{
		self.index_zero = (self.index_zero + 1) % self.max_size;
	}
	else
	{
		self.size++;
	}
	self.successive_outliers = 0;
	float sum = 0;
	for (int i = 0; i < self.size; i++) sum += self.values[(self.index_zero + i) % self.max_size];
	self.mean = sum / (float)self.size;
	return true;
}

<*
 Averages values while rejecting outliers. Several buffers track competing value groups, so a
 jump to a new value takes over once it has enough support.
*>
struct OutlierRemovingSmoother
{
	SmoothingBuffer[3] buffers;
	int min_values_for_mean;
}

<*
 @require size >= 0 && size <= MAX_SMOOTHING
*>
fn void OutlierRemovingSmoother.init(
	&self,
	int size,
	float min_value,
	float max_value,
	float relative_deviation_to_be_an_outlier,
	int max_successive_outliers,
	int min_values_for_mean
)
{
	*self = { .min_values_for_mean = min(min_values_for_mean, size) };
	foreach (&b : self.buffers)
	{
		*b = {
			.max_size = size,
			.min_value = min_value,
			.max_value = max_value,
			.max_relative_deviation = relative_deviation_to_be_an_outlier,
			.max_successive_outliers = max_successive_outliers,
		};
	}
}

<* The smoothed value, or 0 while there is no reliable mean. *>
fn float OutlierRemovingSmoother.push(&self, float value)
{
	bool appended = false;
	foreach (&b : self.buffers)
	{
		if (appended)
		{
			b.count_outlier();
		}
		else
		{
			appended = b.append(value);
		}
	}
	if (self.buffers[0].size < self.min_values_for_mean)
	{
		insertionsort(self.buffers[..], fn int(SmoothingBuffer a, SmoothingBuffer b) => b.size - a.size);
	}
	SmoothingBuffer* best = &self.buffers[0];
	if (best.successive_outliers != 0 || best.size < self.min_values_for_mean) return 0;
	return best.mean;
}