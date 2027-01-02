//Refer to life.dm for caller

/mob/living/carbon/human/proc/handle_disabilities()
	if(disabilities & NERVOUS)
		if(prob(10))
			stuttering = max(10, stuttering)
			return
